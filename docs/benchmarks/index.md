# Reproducible Benchmarks (`SimDES.jl` vs. Julia & Python Peers)

Every performance claim made for HERMES and its open-core Julia discrete-event packages ([`SimCore.jl`](https://github.com/SouKot/SimCore.jl) + [`SimDES.jl`](https://github.com/SouKot/SimDES.jl)) is backed by standalone benchmark scripts that you can clone, inspect, and execute locally without proprietary licenses.

For multi-core CPU and RTX 3070 CUDA pedestrian crowd scaling (`1,000 -> 50,000` agents) vs. `JuPedSim 1.4.2` and `Agents.jl v7.1.3`, see [Crowd Scaling & Cross-Library Comparison](crowd-scaling.md).

---

## 1. Disclosed Hardware, Software & Methodology

| Parameter | Measured Configuration |
| :--- | :--- |
| **CPU** | `12th Gen Intel(R) Core(TM) i9-12900KF` (16 cores / 24 logical CPUs) |
| **OS** | `Linux 7.0.0-48-generic (x86_64)` |
| **Primary Engine** | `Julia v1.13.0`, `SimCore.jl` + `SimDES.jl` (`-t 1` to `-t 8` for PDES) |
| **Julia Peer Packages** | `Agents.jl v7.1.3` (`EventQueueABM`), `ConcurrentSim.jl v1.5.2` (`ResumableFunctions v1.0.8`), `DiscreteEvents.jl v0.3.5` |
| **Python Peer** | `Python 3.14.4`, `SimPy 4.1.2` |
| **Timing Protocol** | Median wall-clock seconds across `3` repeated full runs after JIT warm-up |
| **Accuracy & Determinism** | Every run asserts simulated mean wait/sojourn within `5%` of analytical queueing theory; PDES runs additionally assert **bit-for-bit equality** (`==`) against `SerialDESEngine` on event counts, arrivals, departures, and all per-zone accumulators |

!!! note "How to Read These Benchmark Tables & Terminology"
    New to $M/M/1$ queueing notation, Jackson networks, or conservative PDES lookahead? See the [DES & Queueing Quick-Guide](../verification/des-verification.md#des-primer) first. In every table below:

    - **`Events`** = total arrival + departure discrete transitions processed during the run; **`Median Wall`** = middle runtime of `3` full repetitions.
    - **`Throughput`** = `Events / Median Wall` (million discrete events simulated per second); **`Heap Allocated`** = cumulative dynamic memory churn.
    - **`Measured W_q / W_total`** = time-weighted average wait or total system sojourn time compared against exact analytical queueing theory.
    - **`Serial Determinism / Bit-Exact`** = asserts exact IEEE-754 identity across event counts, arrivals, departures, and zone statistics between parallel `PDES` and `SerialDESEngine`.

    - **Best-Foot-Forward Peer Coding:** `Agents.jl` uses `EventQueueABM` with `autogenerate_on_add = false` (measured both with a minimal persistent station struct and idiomatic per-customer `add_agent!`/`remove_agent!`), `ConcurrentSim.jl` uses idiomatic `@resumable` semi-coroutine processes (`Resource`), and `DiscreteEvents.jl` uses its fastest pure event-scheduling API (`event!(clk, fun(...), after, dt)` — avoiding `Channel`/`Task` overhead). Note that on `Julia v1.13.0`, `DiscreteEvents v0.3.5` currently throws a `Base.isfull(Channel)` method-overwrite error during precompilation and falls back to runtime loading.
    - **Steady-State Post-JIT Timing:** Julia benchmarks run one tiny warm-up before measuring `median_wall_s` and `@allocated` heap bytes (`SimDES.jl` warm-up passes run in `< 1 ms` inside the active Julia session; one-shot CLI startup + JIT adds ~1–2 s).

---

## 2. Benchmark 1 — $M/M/1$ Single-Server Queue (`~2.0M` Events)

Identical continuous-time $M/M/1$ queue ($\lambda = 0.8\,\mathrm{s}^{-1}$, $\mu = 1.0\,\mathrm{s}^{-1}$, utilization $\rho = 0.80$) simulated to $t_{\text{end}} = 1{,}250{,}000\,\mathrm{s}$ (`~1,000,000` arrivals, `~2,000,000` total arrival + departure events), checked against analytical $W_q = \frac{\rho}{\mu(1-\rho)} = 4.000\,\mathrm{s}$[^kleinrock1975]:

| Engine | Language / Style | Events | Median Wall | Throughput | Speedup (`SimDES` vs. Peer) | Heap Allocated | Measured $W_q$ (Theory `4.000 s`) |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| **`Agents.jl v7.1.3`** *(fast station)* | Julia / minimal 1-agent loop (1T) | 1,999,887 | 0.055 s | 36.16M ev/s | `0.52×` *(minimal loop, no DES stats/entities)* | 0.09 MiB | 4.085 s (`2.12%` err) |
| **`Agents.jl v7.1.3`** *(customer agent)* | Julia / per-customer `add_agent!` (1T) | 1,999,887 | 0.087 s | 22.90M ev/s | `0.83×` *(`122×` more RAM)* | 31.09 MiB | 4.085 s (`2.12%` err) |
| **`SimDES.jl Serial`** | Julia / packed flat heap + full DES stats | 1,999,887 | **0.106 s** | **18.91M ev/s** | `1.0×` *(fastest full DES)* | **0.255 MiB** (`0.13 B/ev`) | 4.085 s (`2.12%` err) |
| **`DiscreteEvents.jl v0.3.5`** | Julia / pure `event!` callbacks | 1,999,887 | 2.119 s | 0.944M ev/s | **`20.0×` faster** | 2,073.7 MiB (`~8,130×` more) | 4.085 s (`2.12%` err) |
| **`SimPy 4.1.2`** | Python / generator coroutines | 1,995,199 | 4.256 s | 0.469M ev/s | **`40.2×` faster** | Python GC managed | 3.995 s (`0.13%` err) |
| **`ConcurrentSim.jl v1.5.2`** | Julia / `@resumable` coroutines | 2,000,670 | 7.057 s | 0.284M ev/s | **`66.7×` faster** | 12,042.0 MiB (`~47,200×` more) | 4.091 s (`2.28%` err) |

Why the `20×–67×` gap over traditional DES packages? `ConcurrentSim.jl` allocates a `Process` state machine and event listener closure for each of the ~1M arriving entities (`12 GiB` cumulative churn), and `DiscreteEvents.jl` allocates closure-wrapped `DiscreteEvent` actions (`2.07 GiB`). `SimDES.jl` packs every discrete transition into a 48-byte stack/array value inside a contiguous `FlatBinaryMinHeap`, cutting cumulative heap traffic on the entire 2M-event run to **`0.255 MiB`** (`0.13 B/event`) while maintaining full entity tables, picosecond total-order keys, PASTA queue integrals, and 7-state SEMI E10 residency accounting.

!!! note "Understanding the Single-Core `Agents.jl` vs. `SimDES.jl` / HERMES Studio Trade-Off"
    On a single core, a hand-coded `Agents.jl` `EventQueueABM` loop runs `~25 ns/event` faster on $M/M/1$ (`~28 ns/ev` vs. `~53 ns/ev` in `SimDES.jl`) for four concrete architectural reasons:

    1. **Picosecond total-order FEL vs. raw `Float64` queue (~12–15 ns/ev):** `Agents.jl` keys its event queue on a bare `Float64` timestamp (`8 B`) + `(agent_id, event_idx)`, which is lightweight on 1 core but subject to IEEE-754 tie drift (`0.1 + 0.2 != 0.3`). `SimDES.jl` & HERMES Studio quantize timestamps to integer picoseconds (`to_picoseconds`), pack a universal 48-byte `PackedEvent` with a 24-byte 4-tuple `EventKey(t_ps, priority_eps, source_zone, seq)`, and support lazy cancellation (`cancel!`) — enabling deterministic multi-core PDES.
    2. **Real tracked entities vs. scalar counters (~6–8 ns/ev):** `Agents.jl`'s `fast_station` loop stores no customer entities at all (just `busy::Bool` + `Vector{Float64}`). When customers are represented as actual agents (`add_agent!`/`remove_agent!`), `Agents.jl` drops to `22.9M ev/s` (within `1.21×` of `SimDES.jl`) and allocates **`31.1 MiB`** (`122×` more than `SimDES.jl`'s **`0.255 MiB`**). `SimDES.jl` tracks every entity in `DirectEntityTable{DESAgent}`, `entry_times`, and `zone.in_service` by default so preemption, breakdowns, attribute routing, live Studio click-to-trace editing, and `SimTrace` work out of the box.
    3. **Automatic PASTA integrals & 7-state SEMI E10 residency (~6–8 ns/ev):** The `Agents.jl` script only increments 4 scalar counters (`arrivals`, `departures`, `wait_sum`, `sojourn_sum`). `SimDES.jl` & HERMES Studio automatically accumulate exact PASTA queue integrals ($\bar{L}$), per-zone utilization/uptime, 7-state SEMI E10 residency, and Roser active-period bottleneck streaks on every event.
    4. **Direct callback hops vs. genuine FEL routing (64-zone 1T):** In our `Agents.jl` 64-zone script, intra-line hops (`stage 1→2→3→4`, `5→6→7→8`) invoke `_enqueue_station!` synchronously inside the departure callback, skipping `~1.44M` heap pushes/pops, whereas `SimDES.jl` dispatches every inter-station hop through the FEL so wire delays, blocking backpressure, hooks, and cross-SubModel PDES boundaries behave uniformly.

    **Where `SimDES.jl` & HERMES Studio pull decisively ahead:** `Agents.jl`'s `EventQueueABM` is strictly single-threaded per run (`27.8M ev/s` max on the 64-zone plant; `ensemblerun!` only parallelizes independent seeds). `SimDES.jl`'s `ConservativePDESEngine` scales cleanly across cores to **`43.6M ev/s` (4T, `1.57×` faster than `Agents.jl`)** and **`72.4M ev/s` (8T, `2.60×` faster than `Agents.jl`)** with bit-for-bit (`==`) serial parity (see Benchmark 3 below).

---

## 3. Benchmark 2 — 4-Stage Tandem Conveyor Network (Multi-Core Pipeline Scaling)

A 4-stage serial sortation pipeline (`Stage 1 -> Belt -> Stage 2 -> Belt -> Stage 3 -> Belt -> Stage 4 -> Exit`, $\lambda = 80.0\,\mathrm{s}^{-1}$, $\mu = 100.0\,\mathrm{s}^{-1}$, `5.0 s` physical belt delays, $t_{\text{end}} = 2{,}500\,\mathrm{s}$, analytical Jackson + transit $W_{\text{total}} = 15.20\,\mathrm{s}$[^jackson1957]):

| Engine Mode | Events | Median Wall | Throughput | Speedup vs. `SimPy` | Measured $W_{\text{total}}$ (`15.20 s`) | Serial Determinism |
| :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| **`SimPy 4.1.2` (Python)** | 1,603,300 | 3.881 s | 0.413M ev/s | `1.0×` | 15.205 s (`0.03%` err) | Reference |
| **`SimDES.jl Serial`** | 1,597,957 | 0.154 s | 10.39M ev/s | **`25.2×`** | 15.202 s (`0.01%` err) | **Baseline** |
| **`SimDES.jl PDES (1T)`** | 1,597,957 | 0.163 s | 9.81M ev/s | **`23.8×`** | 15.202 s (`0.01%` err) | **Bit-Exact (`== Serial`)** |
| **`SimDES.jl PDES (2T)`** | 1,597,957 | 0.109 s | 14.60M ev/s | **`35.5×`** (`1.40×` vs. Serial) | 15.202 s (`0.01%` err) | **Bit-Exact (`== Serial`)** |
| **`SimDES.jl PDES (4T)`** | 1,597,957 | **0.088 s** | **18.20M ev/s** | **`44.2×`** (`1.75×` vs. Serial) | 15.202 s (`0.01%` err) | **Bit-Exact (`== Serial`)** |

With bounded wave-front cross-SubModel handoffs keeping each partition's heap and entity table L2-cache-resident, even a small 4-station serial pipeline pipelines cleanly across 4 cores (`1.75×` faster than `SerialDESEngine`, `44.2×` faster than `SimPy`) with zero loss of determinism. For sparse topologies without sufficient lookahead, `ConservativePDESEngine`'s adaptive EWMA gate stays serial automatically.

---

## 4. Benchmark 3 — 64-Zone / 16-SubModel Plant (Multi-Core PDES Scaling)

Scaling up to a realistic **64-zone multi-cell fulfillment plant** (`8` parallel lines $\times$ `8` stations partitioned into `16` independent `SubModelPartition` thread cells of `4` zones each, $\lambda = 20\,\mathrm{s}^{-1}$ per line, $\mu = 25\,\mathrm{s}^{-1}$, where a `5.0 s` physical transfer conveyor between upstream cell `sm` and downstream cell `sm + 8` supplies the causal parallel *lookahead* window[^chandy1979], simulated to $t_{\text{end}} = 1{,}500\,\mathrm{s}$ = **`3,818,045` events**, analytical $W_{\text{total}} = 8 \times 0.20 + 5.0 = 6.60\,\mathrm{s}$):

| Engine Mode | Threads | Events | Median Wall | Throughput | Speedup vs. `SerialDESEngine` | Speedup vs. `ConcurrentSim` | Measured $W_{\text{total}}$ (`6.60 s`) | 64-Zone Determinism |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :--- |
| **`ConcurrentSim.jl v1.5.2`** | 1 | ~3,812,944 | 13.753 s | 0.277M ev/s | `0.03×` | `1.0×` | 6.609 s (`0.14%` err) | — |
| **`Agents.jl v7.1.3` `EventQueueABM`** *(1T max)* | 1 | 3,824,638 | 0.137 s | 27.83M ev/s | `2.76×` | `100.1×` | 6.590 s (`0.15%` err) | Single-threaded only |
| **`SimDES.jl Serial`** | 1 | 3,818,045 | 0.379 s | 10.06M ev/s | `1.00×` | **`36.2×`** | 6.592 s (`0.12%` err) | **Baseline** |
| **`SimDES.jl PDES (1T)`** | 1 | 3,818,045 | 0.281 s | 13.60M ev/s | **`1.35×`** | **`49.0×`** | 6.592 s (`0.12%` err) | **Bit-Exact (`== Serial`)** |
| **`SimDES.jl PDES (2T)`** | 2 | 3,818,045 | 0.156 s | 24.42M ev/s | **`2.43×`** | **`88.0×`** | 6.592 s (`0.12%` err) | **Bit-Exact (`== Serial`)** |
| **`SimDES.jl PDES (4T)`** | 4 | 3,818,045 | **0.088 s** | **43.56M ev/s** | **`4.33×`** | **`156.9×`** (`1.57×` vs. `Agents.jl`) | 6.592 s (`0.12%` err) | **Bit-Exact (`== Serial`)** |
| **`SimDES.jl PDES (8T)`** | 8 | 3,818,045 | **0.053 s** | **72.39M ev/s** | **`7.19×`** | **`260.7×`** (`2.60×` vs. `Agents.jl`) | 6.592 s (`0.12%` err) | **Bit-Exact (`== Serial`)** |

With `87.5%` intra-cell transitions, `5.0 s` inter-cell conveyor lookahead, and bounded wave-front pipelining, `ConservativePDESEngine` scales monotonically from `13.60M` (`1T`) to **`72.39M events/s`** (`8T`)—**`7.19×` faster than `SerialDESEngine`**, **`2.60×` faster than `Agents.jl`**, and **`260.7×` faster than `ConcurrentSim.jl`**—while preserving **exact IEEE-754 identity** across all `64` station accumulators[^chandy1979].

---

## 5. Honest Ecosystem Comparison: Choosing the Right DES Tool

**How to read this table:** Each row compares an architectural capability or constraint across the five discrete-event / event-queue libraries tested above so you can pick the right paradigm cleanly.

| Capability / Criterion | `SimDES.jl` + `SimCore.jl` | `Agents.jl` (`EventQueueABM`) | `ConcurrentSim.jl` | `DiscreteEvents.jl` | `SimPy` (Python) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Raw Throughput & Memory** | **`18.9M` serial / `72.4M` 8T PDES ev/s**; `0.13 B/event` | `22.9M–36.2M` (1T) / `27.8M` 64-zone (1T max) | `~0.28M ev/s`; `12.0 GiB` coroutine churn | `~0.94M ev/s`; `~1 KB/event` | `~0.47M ev/s`; Python GIL |
| **Deterministic Multi-Core PDES** | **Yes** (`ConservativePDESEngine`, bit-exact `1T==8T`) | No (1T per run; `ensemblerun!` for multi-seed) | No (single-threaded) | Experimental multi-clock only | No (single-threaded) |
| **Conveyors & Flow Transformation** | **Built-in** (ZPA/free-flow/indexing, `BlockAtOutlet`, Combiner/Separator/Diverter) | DIY | DIY (`Resource` / `Store`) | DIY (`Clock` + user structs) | DIY (`Resource` / `Container`) |
| **Manufacturing & Intralogistics** | **Built-in** (`GeneralizedFailureModel`, `SetupPolicy`, `ShiftSchedule`, 7-state SEMI E10 bottlenecks, 3D Racks, Path Networks w/ A* detour, AGVs & walking operators) | Spatial grids/graphs (logistics DIY) | DIY | DIY | DIY |
| **Output Analysis & Visualization** | **Built-in** (`StatsPipeline`, `WelchDetector`, `batch_means_ci`, `replicate_parallel` 95% Student-$t$ CIs, `SimTrace`, 10-recipe `SimDESMakieExt`) | `abmplot` (queueing stats DIY) | DIY | DIY | DIY |
| **Imperative `@process` Coroutines** | Not used (zone-graph + `DynamicPolicyRoute` / `HookContext` / `dispatch!`) | Not used (callback actions) | **Best-in-class Julia syntax** | Supported via `Channel` tasks | **Best-in-class Python syntax** |
| **Open-Source License** | **AGPLv3** *(commercial OEM option)* | **MIT** | **MIT** | **MIT** | **MIT** |
| **Julia `1.13` Packaging Health** | Clean precompile, `94.7%` CI coverage | Clean precompile | Clean precompile | Fails precompile (`Channel.isfull` overwrite) | N/A (`pip`) |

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

# Peer Julia Comparisons (Agents.jl, ConcurrentSim.jl & DiscreteEvents.jl in isolated env)
julia --project=/tmp/peer_env -e 'using Pkg; Pkg.add(["Agents","ConcurrentSim","ResumableFunctions","DiscreteEvents","Distributions","JSON"])'
julia --project=/tmp/peer_env peers/bench_mm1_agents_eventqueue.jl
julia --project=/tmp/peer_env peers/bench_pdes_64zone_agents.jl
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
