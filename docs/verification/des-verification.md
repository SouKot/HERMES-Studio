# `SimDES.jl` & `SimCore.jl` Analytical and PDES Verification

Discrete-event queueing, conveyor kinematics, and conservative parallel execution are verified in two open-source Julia General packages:

- **[`SimCore.jl`](https://github.com/SouKot/SimCore.jl)** — Picosecond-quantized `EventKey`, `SimStats` PASTA accumulators, `SimWorld`, and lock-free `LockFreeMPSCQueue`.
- **[`SimDES.jl`](https://github.com/SouKot/SimDES.jl)** — `FlatBinaryMinHeap` Future Event List, analytical runners (`run_mm1!`, `run_mmc!`, `run_mm1k!`, `run_mg1!`, `run_md1!`), ZPA accumulating conveyor zones, `SerialDESEngine`, and `ConservativePDESEngine`.

!!! info "No Duplicated Package Docstrings"
    This page summarizes verification evidence and tolerances relevant to HERMES Studio engineers. For exact function docstrings and source code, consult the [`SimDES.jl`](https://github.com/SouKot/SimDES.jl) and [`SimCore.jl`](https://github.com/SouKot/SimCore.jl) repositories directly.

---

## 0. Discrete-Event & Queueing Terminology Quick-Guide {#des-primer}

If you have not worked with formal queueing theory[^kleinrock1975] or discrete-event simulation textbooks[^law2015] before, use this quick key before reading the scorecards:

| Concept / Notation | Meaning & Physical Intuition |
| :--- | :--- |
| **Kendall's Notation (`A/B/c/K`)** | Standard shorthand for a queueing station: `A` = arrival interval law (`M` = Markov/Poisson random), `B` = service duration law (`M` = exponential random, `D` = deterministic constant, `G` = general distribution), `c` = number of parallel servers (`1`, `4`, ...), `K` = maximum jobs allowed in system before new arrivals block (omitted when infinite). |
| **Core Queue Variables ($\lambda, \mu, \rho, L, W_q, W, \pi_K$)** | $\lambda$ = arrival rate (`jobs/s`), $\mu$ = per-server processing rate (`jobs/s`), $\rho = \lambda/(c\mu)$ = server utilization fraction (`0..1`), $L$ = time-averaged entities in system, $W_q$ = average time waiting in queue before service, $W = W_q + 1/\mu$ = total sojourn time, and $\pi_K$ = fraction of arrivals blocked at a full buffer of size $K$. |
| **PASTA & Time-Weighted Stats** | *Poisson Arrivals See Time Averages*: sampling a counter only every fixed frame misses brief bursts. Integrating queue length continuously over each inter-event interval $\Delta t_k$ makes simulated averages unbiased. |
| **FEL (`FlatBinaryMinHeap`)** | *Future Event List*: the chronological min-heap storing every scheduled event timestamp `t_ps` so the engine jumps straight from one discrete event to the next without fixed timestep ticks. |
| **ZPA Conveyor** | *Zero-Pressure Accumulation*: motorized conveyor zones that halt trailing totes/cartons at a fixed physical safety gap (`pitch + gap`) without pushing or overlapping downstream items. |
| **Conservative PDES**[^chandy1979] | *Parallel Discrete Event Simulation*: runs separate partitions across CPU cores concurrently by guaranteeing via transport delays (*lookahead*) that no worker can send an earlier timestamp than another worker's current clock (zero rollbacks). |
| **Stochastic & Routing Terms** | `MTBF`/`MTTR` = Mean Time Between Failures / Mean Time To Repair; `NHPP` = Non-Homogeneous Poisson Process (time-varying arrival schedules); `NP-HOL` = Non-Preemptive Head-of-Line priority; **Welch warm-up** = discarding initial startup transient before collecting averages. |

---

## 1. Test Coverage & Continuous Integration Summary

- **Code Coverage:** **`94.7%` `src/` line coverage** tracked in public CI across Julia `1.10–1.12` on Linux, macOS, and Windows.
- **Warm-Up Discipline:** `WelchDetector` implements Welch's sliding-window convergence heuristic[^law2015] alongside four explicit `warmup` modes:
  - `:auto` — Welch sliding-window steady-state gate (recommended default for infinite-horizon queueing).
  - `:none` — Terminating / shift-based studies starting empty.
  - `:fixed` — Deterministic burn-in count (`n` arrivals/events).
  - `:immediate` — Bypass gate for pre-warmed states or analytical unit runners.
- **Statistical Integrals:** Every queue occupancy integral ($\bar{L}$) and server utilization ($\rho$) in `SimStats` uses continuous time-weighting over event intervals rather than end-of-frame snapshots.

---

## 2. Single-Node Analytical Queueing Tests (`DES-S-01` – `DES-S-08`)

**How to read this table:** Each row is one automated regression test in `SimDES.jl` run from fixed RNG seeds against closed-form steady-state targets from [Mathematical Formulations](math-formulations.md)[^kleinrock1975]. Columns state the **Test ID**, **Queueing Model & Regime**, **Verified Quantities** compared against theory, **Acceptance Tolerance** (note that finite-sample stochastic runs at high utilization $\rho = 0.90$ naturally exhibit heavier autocorrelation variance, hence `±25%` vs. `±15%` at moderate utilization), and **Status**.

| Test ID | Queueing Model & Regime | Verified Quantities | Acceptance Tolerance | Status |
| :--- | :--- | :--- | :--- | :--- |
| **`DES-S-01`** | $M/M/1$ ($\rho = 0.50$) | $L$, $W_q$, $W$, $\rho$ vs. Kleinrock | `±15%` ($L, W_q$), `±5%` ($\rho$) | **PASS** |
| **`DES-S-02`** | $M/M/1$ high utilization ($\rho = 0.90$) | $L$, $W_q$, $W$, $\rho$ (heavy-tail regime) | `±25%` (long autocorrelation) | **PASS** |
| **`DES-S-03`** | $M/M/1$ utilization sweep ($\rho \in \{0.3, 0.5, 0.7, 0.9\}$) | Strict monotonicity of $L(\rho)$ & curve match | `±25%` each + monotonic | **PASS** |
| **`DES-S-04`** | $M/M/c$ multi-server ($c = 4$) | Per-server $\rho$, Erlang-C $W_q < W_q^{(M/M/1)}$ | `±8%` | **PASS** |
| **`DES-S-05`** | $M/M/1/K$ finite capacity ($K = 5, \rho = 1$) | Blocking probability $\pi_K \approx 1/6$ + monotone in $K$ | `±3%` absolute | **PASS** |
| **`DES-S-06`** | $M/D/1$ deterministic service ($\rho = 0.8$) | $W_q$ Pollaczek–Khinchine (`50%` of $M/M/1$) | `±15%` | **PASS** |
| **`DES-S-07`** | $M/G/1$ Erlang-2 service | Pollaczek–Khinchine $W_q$ non-increasing in $k$ | `±15%` | **PASS** |
| **`DES-S-08`** | Future Event List (`FlatBinaryMinHeap`) | Chronological order & lazy cancellation integrity | Exact invariant | **PASS** |
| **Little's Law** | $M/M/1$ ($\rho = 0.4$) | $L = \lambda_{\text{eff}} W$ and $W = W_q + 1/\mu$ | `±5%` | **PASS** |

---

## 3. Multi-Node Networks, Priorities, Failures & Thinning (`DES-M-01` – `DES-M-07`)

**How to read this table:** Each row verifies one multi-station topology or non-stationary stochastic feature against its exact theorem: **Governing Theorem / Property** states the analytical invariant tested and **Verification Criterion** defines what simulated output must match.

| Test ID | Network / Stochastic Mechanism | Governing Theorem / Property | Verification Criterion | Status |
| :--- | :--- | :--- | :--- | :--- |
| **`DES-M-01`** | Tandem 2-station open queue | Jackson's theorem: $W_{\text{total}} = W_1 + W_2$[^jackson1957] | Analytical additivity match | **PASS** |
| **`DES-M-02`** | 4-node Open Jackson routing network | Traffic balance $\lambda_i = \gamma_i + \sum_j \lambda_j P_{ji}$ | Per-node $\rho_i$ within tolerance | **PASS** |
| **`DES-M-03`** | Non-preemptive priority queue (`NP-HOL`) | Cobham formula: $W_{q,H} < W_{q,L}$[^cobham1954] | Class separation + $\rho_{\text{total}} \approx 0.8$ | **PASS** |
| **`DES-M-04`** | Breakdown & repair (`MTBF` / `MTTR`) | Two-state Markov availability $A = \beta/(\alpha+\beta)$ | $A \approx 0.909$ match | **PASS** |
| **`DES-M-06`** | Time-varying NHPP arrivals | Lewis–Shedler thinning[^lewis1979] | Actual arrivals $\approx \int_0^T \lambda(t)\,dt$ (`±15%`) | **PASS** |
| **`DES-M-07`** | Parallel Fork–Join synchronization | Baccelli–Makowski bound[^baccelli1989] | $\mathbb{E}[W_{\text{FJ}}] > \max_i \mathbb{E}[S_i]$ | **PASS** |

---

## 4. Zero-Pressure Accumulation (`ZPA`) Conveyor Physics Invariants

Conveyor stations (`is_conveyor = true`) verify five deterministic kinematic invariants across `:free_flow`, `:accumulating` (ZPA), and `:indexing` modes:

1. **Physical Headway & Non-Overlap:** Across every accumulated slug on a lane, adjacent entities always maintain $x_i(t) - x_{i+1}(t) \ge p_i + g$.
2. **Accumulation Capacity Bound:** Parked item count never exceeds $\lfloor (L + g)/(p + g) \rfloor$; upstream arrivals block before overlapping the tail.
3. **Downstream Backpressure Propagation & Unblocking:** Blocking a sink or downstream server halts the leading conveyor item immediately upon exit arrival and cascades stoppages sequentially upstream without deadlock upon release.
4. **Pause/Resume Timestamp Continuity:** Pausing and resuming a zone preserves exact remaining physical travel distance and updates downstream FEL timestamps without double-counting sojourn or transit delay.
5. **Strict Conservation Identity:** Across multi-port intake arbitration (`:slot_order`, `:round_robin`, `:longest_queue`, `:highest_fill`), total entities entering minus total departures identically equals instantaneous in-zone + in-transit inventory.

---

## 5. Conservative PDES Bit-for-Bit Determinism

`SimDES.jl` supports transparent execution switching between `SerialDESEngine` and multi-threaded `ConservativePDESEngine`[^chandy1979]:

- **Picosecond Quantized `EventKey`:** All timestamps convert to `Int64` picoseconds alongside `(priority_eps, source_zone, seq)` so floating-point summation order never perturbs event tie-breaking.
- **Per-Zone Seeded `Xoshiro` Streams:** Every zone owns an isolated RNG and partitioned entity-ID sequence so shifting workload across worker threads never alters random variates.
- **Verified Equivalence Gates (Layers 2 & 3):** Automated regression tests (`test_pdes_engine.jl`) assert **exact bit-for-bit equality** (`total_events`, `total_arrivals`, `total_departures`, `wait_time_sum`, and `sojourn_time_sum`) across:
  - `SerialDESEngine(deterministic_mode=true)`
  - `ConservativePDESEngine(..., n_workers=1)`
  - `ConservativePDESEngine(..., n_workers=4, force_parallel=true)`

See the [Reproducible Benchmarks](../benchmarks/index.md) page to run both serial and multi-threaded PDES 4-stage tandem conveyor benchmarks against `SimPy` on your own machine.

!!! note "Output Analysis Roadmap (Post-`v0.2.x`)"
    Single-run PASTA accumulators and Welch warm-up detection are production-ready today. Convenience helpers for automated multi-replication batch-means Student-$t$ intervals and input distribution KS/chi-square goodness-of-fit tests are tracked in the `SimDES.jl` v1.0 roadmap (and already available for crowd egress in [Crowd Verification](crowd-verification.md)).

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^kleinrock1975]: Kleinrock, Leonard (1975). *Queueing Systems, Volume I: Theory*. Wiley-Interscience. [https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101](https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101)
[^law2015]: Law, Averill M. (2015). *Simulation Modeling and Analysis*. McGraw-Hill Education.
[^chandy1979]: Chandy, K. Mani and Misra, Jayadev (1979). *Distributed Simulation: A Case Study in Design and Verification of Distributed Programs*. IEEE Transactions on Software Engineering, Vol. SE-5(5), pp. 440–452. [DOI: 10.1109/TSE.1979.230182](https://doi.org/10.1109/TSE.1979.230182)
[^jackson1957]: Jackson, James R. (1957). *Networks of Waiting Lines*. Operations Research, Vol. 5(4), pp. 518–521. [DOI: 10.1287/opre.5.4.518](https://doi.org/10.1287/opre.5.4.518)
[^cobham1954]: Cobham, Alan (1954). *Priority Assignment in Waiting Line Problems*. Journal of the Operations Research Society of America, Vol. 2(1), pp. 70–76. [DOI: 10.1287/opre.2.1.70](https://doi.org/10.1287/opre.2.1.70)
[^lewis1979]: Lewis, Peter A. W. and Shedler, Gerald S. (1979). *Simulation of Nonhomogeneous Poisson Processes by Thinning*. Naval Research Logistics Quarterly, Vol. 26(3), pp. 403–413. [DOI: 10.1002/nav.3800260304](https://doi.org/10.1002/nav.3800260304)
[^baccelli1989]: Baccelli, François and Makowski, Armand M. and Shwartz, Adam (1989). *The Fork-Join Queue and Related Systems with Synchronization Constraints: Stochastic Ordering and Computable Bounds*. Advances in Applied Probability, Vol. 21(3), pp. 629–660. [DOI: 10.2307/1427640](https://doi.org/10.2307/1427640)

<!-- END:BIB_FOOTNOTES -->
