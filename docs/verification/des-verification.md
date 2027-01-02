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

!!! note "Output Analysis & Multi-Seed Replications"
    Single-run PASTA accumulators, `WelchDetector` warm-up detection, `batch_means_ci`, and multi-threaded `replicate_parallel` (exact 95% Student-$t$ confidence intervals, including per-sink, per-entity-type, and per-zone synchronized Common Random Numbers) are built into `SimCore.jl` + `SimDES.jl` alongside opt-in `SimTrace` recording and 10 Makie diagnostic recipes (`SimDESMakieExt`). Automated input distribution KS/chi-square goodness-of-fit helpers remain tracked on the pre-`v1.0` roadmap.

---

## 6. External Published Textbook & Cross-Simulator Verification

Beyond analytical unit tests, HERMES Studio's full declarative discrete-event stack (distributions, batch/mixed arrivals, sequence-dependent changeovers, generalized failures, shift schedules, re-entrant routing sequences, combiners, separators, storage racks, path networks, forklifts/AGVs, and ZPA loop conveyors) is verified against **six canonical published industrial simulation benchmarks**[^kelton2015][^law2015][^smith2018][^bozer1984][^egbelu1984][^roser2001][^kopp2020].

Every textbook model is cross-checked across 30 replications (95% Student-$t$ confidence intervals) against closed-form theory and/or an independent 50-replication Python reference discrete-event simulator (`Mersenne Twister` + `heapq` FEL):

| Benchmark Case | Published Reference | Capabilities Exercised | HERMES 30-Rep 95% CI vs. Reference | PDES Parity | Status |
| :--- | :--- | :--- | :--- | :---: | :---: |
| **Electronic Assembly & Test** (`Models 4-1 → 4-3`) | Kelton, Sadowski & Zupick[^kelton2015] | Batch arrivals, `Weibull`/`Triangular`/`Exponential`, per-type service rules, calendar failures (`preempt_resume`), 1↔2-operator shift schedule (`finish_current`), 3-sink routing, 2-min transfer delays | Exits `3,193.6` vs. `3,190.5`; Sealer $L_q = 2.06 \pm 0.31$ vs. `1.92 ± 0.19`; all `88/88` KPI checks pass (`0` hooks) | `K = 7` **Bit-Exact** | **PASS** |
| **Small Manufacturing System** (`Models 8-1 → 8-5`) | Kelton, Sadowski & Zupick[^kelton2015] | 3-part re-entrant routing sequences, `0.8×` faster parallel machine (`first_available`), guided cart fleet on path network, closed-loop free-flow & ZPA accumulating conveyors | Model `8-1` exits `141.4` vs. `139.7`; Model `8-2` guided cart util `35.62 ± 0.84%` vs. `35.32 ± 0.77%`; all `60/60` checks pass (`0` hooks) | `K = 6` **Bit-Exact** | **PASS** |
| **5-Station Job Shop & Forklifts** (`Ch. 2.7 & Ch. 13`) | Law[^law2015] | 5 multi-machine stations (`3, 2, 4, 3, 1`), 3 job types, 2-Erlang per-step sequences, 2 manual forklifts + 2 licensed drivers, paired CRN what-if comparison | Classic TP `3.939 ± 0.028/hr` vs. `3.933 ± 0.021/hr` (Station 2 #1 bottleneck `97.0%` vs. `97.3%`); forklift util `20.2 ± 0.3%` vs. `20.3 ± 0.2%`; `+1` Station 2 reduces sojourn `-13.8%` (`sig=true`) | `K = 7` **Bit-Exact** | **PASS** |
| **PCB Assembly, Palletizing & Packaging** (`Ch. 5–9`) | Smith, Sturrock & Kelton[^smith2018] | `BoardA/B` sequence-dependent changeovers, busy-time failures, 3-way QC/rework (`LogNormal`), 4-unit packing `Combiner`, accumulating `Conveyor`, `Separator` unpack, shared operator pool & shift break | Shipped `532.2 ± 12.5` vs. `527.3 ± 5.4`; SMT work `66.5%` (`66.1%`), setup `11.7%` (`11.8%`), fail `3.3%` (`3.5%`); operators `38.9%` (`38.7%`); `15/15` checks pass | Live == Fast Exact | **PASS** |
| **Warehouse AS/RS, AGV Dispatch & Shifting Bottleneck** | Bozer & White[^bozer1984], Egbelu & Tanchoco[^egbelu1984], Roser et al.[^roser2001] | `10×5×2` `StorageRack` (`single_deep` & `lifo_deep`), Chebyshev `E(SC)`/`E(DC)` crane model, 4 automatic AGVs w/ intersection control areas (`nearest_idle` vs. `fifo`), 4-station finite-buffer active-period bottleneck detection | Rack `14.001 s` (`14.0 s`) & `18.001 s` (`18.0 s`); `E(SC) = 18.199 s` (`18.200 s`), `E(DC) = 24.489 s` (`24.516 s`); AGV `NV 48.1% < FIFO 50.6%` (`0` deadlocks); Roser ranks `M4` (`81.4%`) over blocked `M2` (`71.4%` active, `21.9%` blocked) and tracks shift to `M2` (`82.0%`) | 30-Rep CI Exact | **PASS** |
| **Scaled Re-Entrant Semiconductor Fab** | Kopp et al. (*SMT2020*)[^kopp2020] | 22-element, 6-bay cleanroom, 2-layer re-entrant wafer lots, `45 s` inter-bay OHT transfers, EUV Lithography bottleneck w/ reticle setups & PM failures | Litho #1 bottleneck at `92.0%`, TP `16.71 lots/hr`, identical results between Interactive Studio and Fast Batch (`< 1e-9` delta) | `K = 9` **Bit-Exact** | **PASS** |

---

## 7. Multi-Core Conservative PDES Scaling & Replication Crossover

Measured on an 8-core CPU (`julia -t 8`) with **100% bit-exact equivalence (`Serial == PDES-1T == PDES-2T == PDES-4T == PDES-8T`)** verified across every topology:

| Workload | SubModels (`K`) / Min Lookahead | Events | Serial | PDES 1T | PDES 2T | PDES 4T | PDES 8T | Speedup vs. Serial |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Electronic Assembly (`4-2b`)** | `K = 7` / `120 s` | `39,148` | `0.24 M/s` (`161 ms`) | `1.54 M/s` | `2.33 M/s` | `2.32 M/s` | `2.26 M/s` | **`9.61×`** |
| **Small Mfg (`8-1`)** | `K = 6` / `120 s` | `20,445` | `1.14 M/s` (`18 ms`) | `2.05 M/s` | `1.52 M/s` | `1.45 M/s` | `1.44 M/s` | **`1.80×`** |
| **64-Zone Multi-Part Plant** (`service_time_by_type`) | `K = 8` / `20 s` | `3,088,597` | `5.42 M/s` (`570 ms`) | `5.98 M/s` (`517 ms`) | `10.19 M/s` (`303 ms`) | `16.59 M/s` (`186 ms`) | **`22.80 M/s`** (`135 ms`) | **`4.21×`** |
| **Weak Scaling (`8 → 64` zones, `1 → 8` cores)** | `K = P` / `20 s` | `0.32M → 3.09M` | — | `7.30 M/s` (`44 ms`) | `10.92 M/s` (`65 ms`) | `15.41 M/s` (`97 ms`) | **`21.89 M/s`** (`141 ms`) | — |

- **Automatic Execution Planning:** For multi-replication Monte Carlo studies (`n_replications >= 2`), HERMES Studio's execution planner automatically assigns one serial run per core (`cpu_outer_parallel` — completing 24 replications of the 6-bay semiconductor fab in `0.231 s` on 8 cores vs. `0.803 s` on 1 core, **`3.48×` speedup**). For single long-horizon multi-bay runs with sufficient lookahead event density, it switches automatically to multi-core `ConservativePDESEngine`.

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^kleinrock1975]: Kleinrock, Leonard (1975). *Queueing Systems, Volume I: Theory*. Wiley-Interscience. [https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101](https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101)
[^law2015]: Law, Averill M. (2015). *Simulation Modeling and Analysis*. McGraw-Hill Education.
[^chandy1979]: Chandy, K. Mani and Misra, Jayadev (1979). *Distributed Simulation: A Case Study in Design and Verification of Distributed Programs*. IEEE Transactions on Software Engineering, Vol. SE-5(5), pp. 440–452. [DOI: 10.1109/TSE.1979.230182](https://doi.org/10.1109/TSE.1979.230182)
[^jackson1957]: Jackson, James R. (1957). *Networks of Waiting Lines*. Operations Research, Vol. 5(4), pp. 518–521. [DOI: 10.1287/opre.5.4.518](https://doi.org/10.1287/opre.5.4.518)
[^cobham1954]: Cobham, Alan (1954). *Priority Assignment in Waiting Line Problems*. Journal of the Operations Research Society of America, Vol. 2(1), pp. 70–76. [DOI: 10.1287/opre.2.1.70](https://doi.org/10.1287/opre.2.1.70)
[^lewis1979]: Lewis, Peter A. W. and Shedler, Gerald S. (1979). *Simulation of Nonhomogeneous Poisson Processes by Thinning*. Naval Research Logistics Quarterly, Vol. 26(3), pp. 403–413. [DOI: 10.1002/nav.3800260304](https://doi.org/10.1002/nav.3800260304)
[^baccelli1989]: Baccelli, François and Makowski, Armand M. and Shwartz, Adam (1989). *The Fork-Join Queue and Related Systems with Synchronization Constraints: Stochastic Ordering and Computable Bounds*. Advances in Applied Probability, Vol. 21(3), pp. 629–660. [DOI: 10.2307/1427640](https://doi.org/10.2307/1427640)
[^kelton2015]: Kelton, W. David and Sadowski, Randall P. and Zupick, Nancy B. (2015). *Simulation with Arena*. McGraw-Hill Education.
[^smith2018]: Smith, Jeffrey S. and Sturrock, David T. and Kelton, W. David (2018). *Simio and Simulation: Modeling, Analysis, Applications*. Simio LLC.
[^bozer1984]: Bozer, Yavuz A. and White, John A. (1984). *Travel-Time Models for Automated Storage/Retrieval Systems*. IIE Transactions, Vol. 16(4), pp. 329–338. [DOI: 10.1080/07408178408975252](https://doi.org/10.1080/07408178408975252)
[^egbelu1984]: Egbelu, Pius J. and Tanchoco, Jose M. A. (1984). *Characterization of Automatic Guided Vehicle Dispatching Rules*. International Journal of Production Research, Vol. 22(3), pp. 359–374. [DOI: 10.1080/00207548408942459](https://doi.org/10.1080/00207548408942459)
[^roser2001]: Roser, Christoph and Nakano, Masaru and Tanaka, Minoru (2001). *A Practical Bottleneck Detection Method*. Proceedings of the 2001 Winter Simulation Conference (WSC 2001), pp. 949–953. [DOI: 10.1109/WSC.2001.977398](https://doi.org/10.1109/WSC.2001.977398)
[^kopp2020]: Kopp, Denny and Hassoun, Michael and Kalir, Adar and Mönch, Lars (2020). *SMT2020 –- A Semiconductor Manufacturing Testbed*. IEEE Transactions on Semiconductor Manufacturing, Vol. 33(4), pp. 522–531. [DOI: 10.1109/TSM.2020.3001933](https://doi.org/10.1109/TSM.2020.3001933)

<!-- END:BIB_FOOTNOTES -->
