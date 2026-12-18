# Reproducible Benchmarks (`SimDES.jl` vs. Julia & Python Peers)

Every performance claim made for HERMES and its open-core Julia discrete-event packages ([`SimCore.jl`](https://github.com/SouKot/SimCore.jl) + [`SimDES.jl`](https://github.com/SouKot/SimDES.jl)) is backed by standalone benchmark scripts that you can clone, inspect, and execute locally without proprietary licenses.

For multi-core CPU and RTX 3070 CUDA pedestrian crowd scaling (`1,000 -> 50,000` agents) vs. `JuPedSim 1.4.2` and `Agents.jl v7.1.3`, see [Crowd Scaling & Cross-Library Comparison](crowd-scaling.md).

---

## 1. Disclosed Hardware, Software & Methodology

| Parameter | Measured Configuration |
| :--- | :--- |
| **CPU** | `12th Gen Intel(R) Core(TM) i9-12900KF` (16 cores / 24 logical CPUs) |
| **OS** | `Linux 7.0.0-48-generic (x86_64)` |
| **Primary Engine** | `Julia v1.13.0`, `SimCore.jl v0.3.0`, `SimDES.jl v0.2.0` (`-t 4` / `-t 8` for PDES) |
| **Julia Peer Packages** | `ConcurrentSim.jl v1.5.2` (`ResumableFunctions v1.0.8`), `DiscreteEvents.jl v0.3.5` |
| **Python Peer** | `Python 3.14.4`, `SimPy 4.1.2` |
| **Timing Protocol** | Median wall-clock seconds across `3` repeated full runs after JIT warm-up |
| **Accuracy & Determinism** | Every run asserts simulated mean wait/sojourn within `5%` of analytical queueing theory; PDES runs additionally assert **bit-for-bit equality** (`==`) against `SerialDESEngine` on event counts, arrivals, departures, and all per-zone accumulators |

!!! note "How to Read These Benchmark Tables & Terminology"
    New to $M/M/1$ queueing notation, Jackson networks, or conservative PDES lookahead? See the [DES & Queueing Quick-Guide](../verification/des-verification.md#des-primer) first. In every table below:

    - **`Events`** = total arrival + departure discrete transitions processed during the run; **`Median Wall`** = middle runtime of `3` full repetitions.
    - **`Throughput`** = `Events / Median Wall` (million discrete events simulated per second); **`Heap Allocated`** = cumulative dynamic memory churn.
    - **`Measured W_q / W_total`** = time-weighted average wait or total system sojourn time compared against exact analytical queueing theory.
    - **`Serial Determinism / Bit-Exact`** = asserts exact IEEE-754 identity across event counts, arrivals, departures, and zone statistics between parallel `PDES` and `SerialDESEngine`.

    - **Best-Foot-Forward Peer Coding:** `ConcurrentSim.jl` uses idiomatic `@resumable` semi-coroutine processes (`Resource`), while `DiscreteEvents.jl` uses its fastest pure event-scheduling API (`event!(clk, fun(...), after, dt)` — avoiding `Channel`/`Task` overhead). Note that on `Julia v1.13.0`, `DiscreteEvents v0.3.5` currently throws a `Base.isfull(Channel)` method-overwrite error during precompilation and falls back to runtime loading.
    - **Steady-State Post-JIT Timing:** Julia benchmarks run one tiny warm-up before measuring `median_wall_s` and `@allocated` heap bytes (`SimDES.jl` warm-up passes run in `0.27 ms` inside the active Julia session; one-shot CLI startup + JIT adds ~1–2 s).

---

## 2. Benchmark 1 — $M/M/1$ Single-Server Queue (`~2.0M` Events)

Identical continuous-time $M/M/1$ queue ($\lambda = 0.8\,\mathrm{s}^{-1}$, $\mu = 1.0\,\mathrm{s}^{-1}$, utilization $\rho = 0.80$) simulated to $t_{\text{end}} = 1{,}250{,}000\,\mathrm{s}$ (`~1,000,000` arrivals, `~2,000,000` total arrival + departure events), checked against analytical $W_q = \frac{\rho}{\mu(1-\rho)} = 4.000\,\mathrm{s}$[^kleinrock1975]:

| Engine | Language / Style | Events | Median Wall | Throughput | Speedup (`SimDES` vs. Peer) | Heap Allocated | Measured $W_q$ (Theory `4.000 s`) |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| **`SimDES.jl Serial`** | Julia / packed flat heap | 1,999,887 | **0.145 s** | **13.79M ev/s** | `1.0×` *(fastest)* | **3.47 MiB** (`~1.8 B/ev`) | 4.085 s (`2.12%` err) |
| **`DiscreteEvents.jl v0.3.5`** | Julia / pure `event!` callbacks | 1,999,887 | 2.119 s | 0.944M ev/s | **`14.6×` faster** | 2,073.7 MiB (`597×` more) | 4.085 s (`2.12%` err) |
| **`SimPy 4.1.2`** | Python / generator coroutines | 1,995,199 | 4.256 s | 0.469M ev/s | **`29.4×` faster** | Python GC managed | 3.995 s (`0.13%` err) |
| **`ConcurrentSim.jl v1.5.2`** | Julia / `@resumable` coroutines | 2,000,670 | 7.057 s | 0.284M ev/s | **`48.7×` faster** | 12,042.0 MiB (`~3,468×` more) | 4.091 s (`2.28%` err) |

Why the `15×–49×` gap? `ConcurrentSim.jl` allocates a `Process` state machine and event listener closure for each of the ~1M arriving entities (`12 GiB` cumulative churn), and `DiscreteEvents.jl` allocates closure-wrapped `DiscreteEvent` actions (`2.07 GiB`). `SimDES.jl` packs every discrete transition into a 48-byte stack/array value inside a contiguous `FlatBinaryMinHeap`, cutting cumulative heap traffic on the entire 2M-event run to **`3.47 MiB`**.

---

## 3. Benchmark 2 — 4-Stage Tandem Conveyor Network (Overhead Crossover)

A small 4-stage serial sortation pipeline (`Stage 1 -> Belt -> Stage 2 -> Belt -> Stage 3 -> Belt -> Stage 4 -> Exit`, $\lambda = 80.0\,\mathrm{s}^{-1}$, $\mu = 100.0\,\mathrm{s}^{-1}$, `5.0 s` physical belt delays, $t_{\text{end}} = 2{,}500\,\mathrm{s}$, analytical Jackson + transit $W_{\text{total}} = 15.20\,\mathrm{s}$[^jackson1957]):

| Engine Mode | Events | Median Wall | Throughput | Speedup vs. `SimPy` | Measured $W_{\text{total}}$ (`15.20 s`) | Serial Determinism |
| :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| **`SimPy 4.1.2` (Python)** | 1,603,300 | 3.881 s | 0.413M ev/s | `1.0×` | 15.205 s (`0.03%` err) | Reference |
| **`SimDES.jl Serial`** | 1,597,957 | **0.212 s** | **7.54M ev/s** | **`18.3×`** | 15.202 s (`0.01%` err) | **Baseline** |
| **`SimDES.jl PDES (1T)`** | 1,597,957 | 0.623 s | 2.56M ev/s | **`6.2×`** | 15.202 s (`0.01%` err) | **Bit-Exact (`== Serial`)** |
| **`SimDES.jl PDES (2T)`** | 1,597,957 | 0.604 s | 2.64M ev/s | **`6.4×`** | 15.202 s (`0.01%` err) | **Bit-Exact (`== Serial`)** |
| **`SimDES.jl PDES (4T)`** | 1,597,957 | 0.606 s | 2.64M ev/s | **`6.4×`** | 15.202 s (`0.01%` err) | **Bit-Exact (`== Serial`)** |

This small 4-station test intentionally exposes the **lower bound of PDES parallel granularity**: when each station executes trivial exponential arithmetic (~130 ns/event) and cross-partition handoffs happen on 3 of every 4 hops, cross-thread mailbox drains outweigh multi-core gains over `SerialDESEngine`. For sparse or small topologies, `ConservativePDESEngine`'s adaptive Exponentially Weighted Moving Average (`EWMA`) gate stays serial automatically.

---

## 4. Benchmark 3 — 64-Zone / 16-SubModel Plant (Multi-Core PDES Scaling)

Scaling up to a realistic **64-zone multi-cell fulfillment plant** (`8` parallel lines $\times$ `8` stations partitioned into `16` independent `SubModelPartition` thread cells of `4` zones each, $\lambda = 20\,\mathrm{s}^{-1}$ per line, $\mu = 25\,\mathrm{s}^{-1}$, where a `5.0 s` physical transfer conveyor between upstream cell `sm` and downstream cell `sm + 8` supplies the causal parallel *lookahead* window[^chandy1979], simulated to $t_{\text{end}} = 1{,}500\,\mathrm{s}$ = **`3,818,045` events**, analytical $W_{\text{total}} = 8 \times 0.20 + 5.0 = 6.60\,\mathrm{s}$):

| Engine Mode | Threads | Events | Median Wall | Throughput | Speedup vs. `SerialDESEngine` | Speedup vs. `ConcurrentSim` | Measured $W_{\text{total}}$ (`6.60 s`) | 64-Zone Determinism |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :--- |
| **`ConcurrentSim.jl v1.5.2`** | 1 | ~3,812,944 | 13.753 s | 0.277M ev/s | `0.04×` | `1.0×` | 6.609 s (`0.14%` err) | — |
| **`SimDES.jl Serial`** | 1 | 3,818,045 | 0.557 s | 6.86M ev/s | `1.00×` | **`24.7×`** | 6.592 s (`0.12%` err) | **Baseline** |
| **`SimDES.jl PDES (1T)`** | 1 | 3,818,045 | 0.610 s | 6.26M ev/s | `0.91×` | **`22.6×`** | 6.592 s (`0.12%` err) | **Bit-Exact (`== Serial`)** |
| **`SimDES.jl PDES (2T)`** | 2 | 3,818,045 | 0.375 s | 10.18M ev/s | **`1.48×`** | **`36.7×`** | 6.592 s (`0.12%` err) | **Bit-Exact (`== Serial`)** |
| **`SimDES.jl PDES (4T)`** | 4 | 3,818,045 | 0.217 s | 17.60M ev/s | **`2.57×`** | **`63.4×`** | 6.592 s (`0.12%` err) | **Bit-Exact (`== Serial`)** |
| **`SimDES.jl PDES (8T)`** | 8 | 3,818,045 | **0.128 s** | **29.80M ev/s** | **`4.34×`** | **`107.4×`** | 6.592 s (`0.12%` err) | **Bit-Exact (`== Serial`)** |

With `87.5%` intra-cell transitions and `5.0 s` inter-cell conveyor lookahead, `ConservativePDESEngine` scales monotonically from `6.26M` (`1T`) to **`29.80M events/s`** (`8T`)—**`4.34×` faster than `SerialDESEngine`** and **`107.4×` faster than `ConcurrentSim.jl`**—while preserving **exact IEEE-754 identity** across all `64` station accumulators[^chandy1979].

---

## 5. Honest Ecosystem Comparison: Choosing the Right DES Tool

**How to read this table:** Each row compares an architectural capability or constraint across the four discrete-event libraries tested above so you can pick the right paradigm cleanly (process-style `@resumable` coroutines vs. compiled high-throughput PDES).

| Capability / Criterion | `SimDES.jl` + `SimCore.jl` | `ConcurrentSim.jl` | `DiscreteEvents.jl` | `SimPy` (Python) |
| :--- | :--- | :--- | :--- | :--- |
| **Raw Throughput & Memory** | **`13.8M` serial / `29.8M` 8T PDES ev/s**; `~1.8 B/event` | `~0.28M ev/s`; heavy coroutine allocation | `~0.94M ev/s`; `~1 KB/event` | `~0.47M ev/s`; Python GIL |
| **Deterministic Multi-Core PDES** | **Yes** (`ConservativePDESEngine`, bit-exact `1T==8T`) | No (single-threaded) | Experimental multi-clock only | No (single-threaded) |
| **Conveyor Physics & PASTA Stats** | **Built-in** (ZPA/free-flow/indexing, `SimStats`, `WelchDetector`) | DIY (`Resource` / `Store`) | DIY (`Clock` + user structs) | DIY (`Resource` / `Container`) |
| **Imperative `@process` Coroutines** | Not used (zone-graph + `HermesAPI` event hooks) | **Best-in-class Julia syntax** | Supported via `Channel` tasks | **Best-in-class Python syntax** |
| **Open-Source License** | **AGPLv3** *(commercial OEM option)* | **MIT** | **MIT** | **MIT** |
| **Julia `1.13` Packaging Health** | Clean precompile, `94.7%` CI coverage | Clean precompile | Fails precompile (`Channel.isfull` overwrite) | N/A (`pip`) |

---

## 6. Reproduce Every Benchmark Locally

```bash
git clone https://github.com/SouKot/HERMES-Studio.git
cd HERMES-Studio/docs_portal/benchmarks

# Core SimDES.jl vs. SimPy (~15s quick / ~60s full)
python3 -m pip install -r requirements.txt
julia --project=. -e 'using Pkg; Pkg.instantiate()'
bash run_all.sh --quick
bash run_all.sh --full

# 64-Zone Multi-Core PDES Scaling (8 threads)
julia --project=. -t 8 bench_pdes_scaling_simdes.jl --t-end 1500 --repeats 3

# Peer Julia Comparisons (ConcurrentSim.jl & DiscreteEvents.jl in isolated env)
julia --project=/tmp/peer_env -e 'using Pkg; Pkg.add(["ConcurrentSim","ResumableFunctions","DiscreteEvents","Distributions","JSON"])'
julia --project=/tmp/peer_env peers/bench_mm1_concurrentsim.jl
julia --project=/tmp/peer_env peers/bench_mm1_discreteevents.jl
julia --project=/tmp/peer_env peers/bench_pdes_64zone_concurrentsim.jl
```

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^kleinrock1975]: Kleinrock, Leonard (1975). *Queueing Systems, Volume I: Theory*. Wiley-Interscience. [https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101](https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101)
[^jackson1957]: Jackson, James R. (1957). *Networks of Waiting Lines*. Operations Research, Vol. 5(4), pp. 518–521. [DOI: 10.1287/opre.5.4.518](https://doi.org/10.1287/opre.5.4.518)
[^chandy1979]: Chandy, K. Mani and Misra, Jayadev (1979). *Distributed Simulation: A Case Study in Design and Verification of Distributed Programs*. IEEE Transactions on Software Engineering, Vol. SE-5(5), pp. 440–452. [DOI: 10.1109/TSE.1979.230182](https://doi.org/10.1109/TSE.1979.230182)

<!-- END:BIB_FOOTNOTES -->
