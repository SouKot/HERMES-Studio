# `SimCrowd` Pedestrian & Evacuation V&V Dossier

`SimCrowd` (HERMES Studio's microscopic, mesoscopic, and GPU-accelerated pedestrian dynamics engine) is verified under a **strict zero-override empirical protocol**: every algorithm is evaluated under **one fixed documented default parameter set** across every benchmark, and tests outside an algorithm's mathematical regime are honestly reported as `N/A` rather than marked `PASS`.

---

## 0. Pedestrian Simulation Primer: Macro, Meso, Micro & Projection {#crowd-primer}

Pedestrian and evacuation simulation is traditionally decomposed into a **three-level behavioral hierarchy** (Hoogendoorn & Bovy[^hoogendoorn2004]) plus an optional **numerical contact solver**. Each layer solves a distinct physical or decision-making problem at a different time and length scale:

```mermaid
flowchart TB
    MACRO["1. Macroscopic (Strategic · Minutes / Building)<br/>Destination choice, activity itinerary, pre-movement delay"] -->|"Assigned goal / next waypoint"| MESO["2. Mesoscopic (Tactical · Seconds / Rooms & Stairs)<br/>Shortest navigable path around walls, doors, stairs & smoke"]
    MESO -->|"Unit preferred direction d_hat(x)"| MICRO["3. Microscopic (Operational · 0.01–0.05 s / 0.2–3 m)<br/>Instantaneous velocity/force avoiding neighbors & walls"]
    MICRO -->|"Candidate step velocity & position"| PROJ["4. Contact Projection (Solver Post-Step · Body Radius)<br/>Optional geometric non-overlap constraint (:xpbd or :none)"]
```

### How the Four Layers Work Together

The table below maps each layer (row) to the physical question it solves, why omitting it breaks realism, and which HERMES Studio options implement it:

| Decision Layer | Human Question Solved | Spatial & Temporal Scale | Why It Is Necessary | HERMES Implementations |
| :--- | :--- | :--- | :--- | :--- |
| **1. Macroscopic** *(Strategic)* | *"Where am I going next, and when do I start walking?"* | Minutes · Whole facility | Local collision avoidance knows nothing about flight schedules, check-in queues, pre-movement reaction times, or DES gates. | `:itinerary` (multi-stop waypoint sequence), `:flow_graph` (exit allocation & DES turnstile links), demographic speed distributions |
| **2. Mesoscopic** *(Tactical)* | *"Which corridor, corner, door, or staircase reaches that destination without walking into walls?"* | Seconds to minutes · Corridors, rooms, floors | A straight vector to an exit walks people directly into partitions; tactical fields route around geometry, congestion, and hazard zones. | **`:fmm`** (`GPU Fast-Sweeping FMM`[^sethian1999]: 2D grid geodesic arrival time field $T(\mathbf{x})$ for dynamic rerouting); **`:mlecm`** (`Multi-Layer LCT + IRM`: multi-floor clearance triangulation for arbitrary body radii) |
| **3. Microscopic** *(Operational)* | *"How do I adjust my speed and heading right now to avoid colliding with people nearby?"* | `0.01–0.05 s` steps · `0.2–3 m` neighborhood | Pathfinding gives a direction toward the door, not realistic walking speed drop-off in crowds, doorway arching, opposing lane formation, or crush forces. | **Tier-1 Certified:** `:csm_v3`, `:ttc`, `:gcf`, `:sfm_viscous` · **Tier-2 Reference:** `:gcfm`, `:orca`, `:csm_classic`, `:sfm_coulomb`, `:hybrid_fsm` |
| **4. Contact Projection** *(Solver Post-Step)* | *"Did two pedestrians still overlap geometrically after integrating forward by $\Delta t$?"* | Same step $\Delta t$ · Body radius (`~0.18–0.25 m`) | First-order velocity models stepped at larger $\Delta t$ (e.g., `0.05 s`) can numerically clip bodies; geometric projection enforces hard non-overlap, whereas physical spring-contact models (`SFM`) already resolve body squeeze via forces. | **`:xpbd`** (Extended Position Based Dynamics[^macklin2016xpbd] — compliant constraint solver used by `CSM-V3`, `GCF`, `ORCA`); **`:none`** (mandatory for `SFM-Viscous` & `TTC`) |

### Mesoscopic Navigation Algorithms: How They Work, Pros & Cons

Mesoscopic navigators translate building geometry, multiple floor levels, and live congestion or smoke blockages into a collision-free preferred walking direction $\hat{\mathbf{d}}(\mathbf{x})$ for every agent. **How to read this table:** Each row compares one tactical pathfinder across its underlying mathematical method (**How It Works**), **Strengths (Pros)**, and **Limitations (Cons)**.

| Navigator (`id`) | How It Works | Strengths (Pros) | Limitations (Cons) | Best-Suited Regime |
| :--- | :--- | :--- | :--- | :--- |
| **Fast-Sweeping Eikonal `FMM`** (`:fmm`)[^sethian1999] | Discretizes a 2D floor onto a uniform Cartesian grid (`cs = 0.25 m`) and solves the upwind Eikonal PDE $\|\nabla T(\mathbf{x})\| = 1/F(\mathbf{x})$ (`4`-sweep GPU `16×16` shared-memory kernel) for shortest-time arrival surfaces $T(\mathbf{x})$; agents sample $-\nabla T(\mathbf{x})$ via $O(1)$ bilinear interpolation. | Smooth geodesic corner-hugging; fast live dynamic rebuilds when smoke blocks rooms or exits close (`0.617 ms` on `100×100` CUDA); handles arbitrary obstacle layouts without meshing failures. | Single-floor 2D grid only (`N/A` on multi-storey vertical routing); uniform grid resolution caps sub-cell doorway precision and uses one global obstacle margin. | Single-floor evacuations, dynamic smoke/hazard rerouting, high-density crush fields. |
| **Multi-Layer `LCT` + `IRM`** (`:mlecm`) | Builds a continuous Constrained Delaunay Triangulation (`MultiLayerLCT` / `CDTCorridorMap`) directly from `WallSegment` geometry across floors connected by `VerticalPortal` stairs/escalators (*van Toll, Cook IV & Geraerts 2015*), caches reverse-Dijkstra trees with $O(1)$ congestion/smoke impedance updates, and steers through portals via `FlatCorridorTable` + `IRM`. | True multi-storey support; continuous exact geometry with **arbitrary per-agent body radius clearance** (standard walkers, luggage carts, wheelchairs); `0.0 m` CPU–CUDA parity and `0.0145 ms` (`50k` agents) GPU query time. | Graph topology & dynamic impedance rebuilds run on CPU (GPU consumes precomputed corridor tables); heavier initial geometry triangulation than a grid. | Multi-floor terminals, complex concourses, mixed agent sizes, overflow rerouting (`RiMEA T8/T11/T14`). |
| **Indicative Route Method** (`:irm`) | Projects each agent onto a corridor centerline polyline and advances a continuous smooth lookahead attraction target ahead along the route (*Karamouzas / van Toll 2015*). | Completely prevents 90° corner vertex clipping with negligible runtime overhead. | Single-corridor polyline only — cannot solve branching multi-exit or multi-floor networks without `:mlecm` *(embedded automatically inside `:mlecm` for general scenes)*. | Standalone single-corridor bends & corner-rounding tests (`RiMEA T6`). |

### Microscopic Algorithms: Tier-1 Flagships (Pros & Cons)

No single microscopic equation in pedestrian physics captures every human regime simultaneously. Rather than tuning parameters per benchmark, HERMES locks each certified Tier-1 model to **one fixed configuration** for its valid physical regime. **How to read this table:** Compare the underlying steering law, empirical strengths, and physical trade-offs of each certified flagship before selecting a solver in `Scene Properties`.

| Algorithm (`id`) | Core Physical Mechanism | Strengths (Pros) | Limitations (Cons) | Best-Suited Regime |
| :--- | :--- | :--- | :--- | :--- |
| **`CSM-V3` Rotational Steering** (`:csm_v3`)[^tordeux2016] | 1st-order exponential speed–headway law ($T = 0.75\,\mathrm{s}$) + smooth heading relaxation ($\tau_\theta = 0.30\,\mathrm{s}$) + `XPBD` non-overlap projection. | Tightest Weidmann FD fit (`7.3%` max err), linear Seyfried doorway scaling ($R^2 = 0.994$), realistic `1.13 ped/(m·s)` door discharge, oscillation-free at large `dt = 0.05 s`, fastest 8T CPU (`4.45 ms` / `50k`) & CUDA (`0.277 ms`). | Lower head-on counterflow lane order than `TTC` ($\Phi_{\text{lane}} = 0.556 < 0.60$); does not model panic-crush arching (`Faster-is-Slower`). | Building evacuation, unidirectional bottlenecks, smoke egress, RiMEA/IMO compliance. |
| **`Karamouzas TTC`** (`:ttc`)[^karamouzas2014] | 2nd-order repulsive force from the gradient of damped inverse-square time-to-collision energy $E(\tau_{ij}) = k\tau_{ij}^{-2}e^{-\tau_{ij}/\tau_0}$ + tactical yielding & right-hand bias. | Strong spontaneous bidirectional lanes ($\Phi_{\text{lane}} = 0.718$, `0` deadlocks in IMO-8); **zero jitter in stationary waiting queues/halos** ($\tau_{ij} \to \infty$); smooth anticipatory weaving at `dt = 0.05 s`. | Over-fast at medium unidirectional densities (`65.0%` Weidmann FD err); not calibrated for dense crush ($\rho > 2.5\text{–}3.0\,\mathrm{ped/m^2}$). | Airports, wide concourses, crossing/bidirectional corridors ($\rho \le 2.5\,\mathrm{ped/m^2}$). |
| **`Circular GCF`** (`:gcf`)[^chraibi2010] | 2nd-order Generalized Centrifugal Force scaling dynamically with relative approach speed $(\eta v_0 + v_{ij})^2 / d_{ij}$ + `XPBD`. | Pure Newtonian force formulation that still matches Weidmann FD (`14.4%` err), Seyfried width scaling ($R^2 = 0.987$), and doorway flow (`1.10 ped/s`). | Requires finer integration step (`dt = 0.01 s`, `5×` more steps/sec than `CSM-V3`); weak opposing lane formation ($\Phi_{\text{lane}} = 0.084$); slight static queue jitter. | Force-based fundamental diagram & doorway capacity verification. |
| **`Helbing SFM-Viscous`** (`:sfm_viscous`)[^helbing2000] | 2nd-order Social Force SDE with exponential socio-psychological repulsion + stiff Hookean body compression ($k = 120{,}000\,\mathrm{N/m}$) and **unbounded viscous friction ($\mu = \infty$)** (`:none` projection). | **Only Tier-1 law** that physically reproduces extreme crowd crush ($\rho > 4.5\,\mathrm{ped/m^2}$) and doorway clogging / "Faster-is-Slower" (`1.83×` verified FiS). | Requires small timestep (`dt <= 0.02 s`, default `0.01 s`) for Euler stability; poor moderate-density FD match (`72.3%` err) and weak counterflow lanes ($\Phi_{\text{lane}} = 0.106$). | Extreme high-density panic crush & doorway arching ($\rho > 4.5\,\mathrm{ped/m^2}$). |

### Tier-2 Reference & Experimental Microscopic Algorithms (Deep-Dive, Pros & Cons)

HERMES retains `5` additional microscopic solvers as **Tier-2 baselines** so researchers can reproduce classic literature (`JuPedSim`, `RVO2`, textbook Helbing `SFM`) and benchmark experimental hybrids head-to-head without mixing them into certified compliance defaults. **How to read this table:** Each row explains the algorithm's mechanics, where it performs well, why it falls short of Tier-1 certification, and its exact practical role.

| Algorithm (`id`) | How It Works | Strengths (Pros) | Limitations (Cons) | Why Tier-2 Instead of Tier-1 |
| :--- | :--- | :--- | :--- | :--- |
| **Elliptical `GCFM`** (`:gcfm`)[^chraibi2010] | Replaces circular agent disks with velocity-elongated ellipses whose longitudinal/lateral semi-axes $a(v), b(v)$ adapt with walking speed. | Strong Weidmann FD (`9.8%` err) and Seyfried ($R^2 = 0.990$) accuracy; anisotropic shoulder clearance (`1.09 ped/s` door flow). | Approximates neighbor $j$ as circular disk of radius $a_0$; requires `dt = 0.01–0.02 s`; weak counterflow lanes ($\Phi_{\text{lane}} = 0.152$). | `:csm_v3` achieves even better FD/Seyfried accuracy at `5×` larger `dt = 0.05 s`, and `:gcf` is simpler as the Tier-1 force baseline. |
| **`ORCA / RVO2` + XPBD** (`:orca`)[^vandenberg2011] | Solves a per-agent 2D linear program (`LP2`, falling back to `LP3` under infeasibility) over half-plane Optimal Reciprocal Collision Avoidance velocity constraints. | Provably collision-free at low/medium density; stable at large `dt` (`0.05–0.10 s`); clean crossing lanes ($\Phi_{\text{lane}} = 0.744$). | Agents maintain full `1.34 m/s` free-flow speed even at $\rho = 3.0$ (`305.2%` Weidmann FD err) and over-discharge doors at `2.83 ped/s`; `LP2` fails above $\rho \approx 3.5$ without `XPBD`; eliminates panic FiS. | Excellent for robotics/game navigation, but physically invalid for density-dependent human evacuation timing. |
| **`CSM-Classic`** (`:csm_classic`)[^tordeux2016] | Original first-order Collision-Free Speed Model (`JuPedSim` V1 baseline) with uncalibrated headway $T = 1.0\,\mathrm{s}$ and instantaneous velocity-heading updates (no $\tau_\theta$ inertia). | Exact reference reproduction of classic `JuPedSim V1` bottleneck & Seyfried curves ($R^2 = 0.995$, `1.38 ped/s`). | Instantaneous heading flips cause lateral corridor oscillation; `T = 1.0 s` gives `26.8%` Weidmann FD deviation; lacks panic FiS. | Strictly superseded by calibrated rotational `:csm_v3` (`7.3%` FD err, smooth turning). |
| **`Helbing SFM-Coulomb`** (`:sfm_coulomb`)[^helbing2000] | Identical to `:sfm_viscous` except tangential body sliding friction is capped by Coulomb's law ($\mu = 0.5 \times$ normal contact force). | Matches textbook Coulomb friction force formulations (`1.18 ped/s` door flow). | Capping sliding friction lets overlapping bodies slip past each other instead of arching, suppressing Faster-is-Slower (`N/A` on `Helbing-FiS`) and producing overly steep Seyfried slope (`2.51`). | Strictly superseded by `:sfm_viscous` ($\mu = \infty$) for panic crush and `:csm_v3`/`:gcf` for normal egress. |
| **`Hybrid FSM` (`ORCA ↔ SFM`)** (`:hybrid_fsm`) | HERMES in-house heuristic (inspired by *Menge* BFSM, *Curtis et al. 2016*). Tracks exponentially smoothed neighbor density $\rho_{\text{ema}} \leftarrow 0.33\,\rho_{\text{local}} + 0.67\,\rho_{\text{ema}}$ ($\rho_{\text{local}} = n_{\text{nbr}}/(\pi r_d^2)$, $r_d = 2.0\,\mathrm{m}$) and switches with hysteresis from **`ORCA_MODE`** to **`SFM_MODE`** at $\rho_{\text{on}} = 3.5\,\mathrm{ped/m^2}$, returning below $\rho_{\text{off}} = 2.5\,\mathrm{ped/m^2}$. | Bridges collision-free `ORCA` concourse motion into `SFM` contact forces in dense crushes (`Helbing-FiS = 1.33`, `0.0 m` CUDA parity). | Below $3.5\,\mathrm{ped/m^2}$ it inherits `ORCA`'s flat speed curve (`297.3%` FD err, Seyfried slope `5.05`); causes broken reciprocity where `ORCA` and `SFM` agents meet; ~`5–10×` slower (`71.5 ms` @ `10k`); not externally peer-reviewed. | Retained strictly as Tier-2 `:experimental` for R&D comparison; excluded from `recommend_crowd_stack` and compliance work. |

### Key Standards, Regulatory Tests & Empirical Phenomena (Quick Reference)

Before reading the scorecards below, use this reference table to look up every external standard and physical phenomenon cited on this page:

| Term / Acronym | Type & Origin | Plain-English Definition & What It Measures |
| :--- | :--- | :--- |
| **RiMEA `3.0.0` (`T1–T15`)**[^rimea2016] | Regulatory guideline *(Germany / EU)* | *Richtlinie für Mikroskopische Entfluchtungsanalysen* — 15 standardized evacuation tests (`T1–T15`) checking free-flow speed, stairs, fundamental diagram, reaction time, 90° corners, demographics, multi-floor isolation, exit choice, and bottlenecks. |
| **IMO `MSC.1/Circ.1533` (`Tests 1–12`)**[^imo2016] | Maritime evacuation standard *(UN IMO)* | International Maritime Organization guidelines specifying 12 quantitative evacuation verification tests (`Tests 1–12`), including corridor counterflow (`Test 8`) and doorway flow rate (`Test 4`). |
| **`ISO 20414:2020`**[^iso20414] | International standard *(ISO)* | Fire safety engineering verification protocol requiring smoke-visibility speed degradation, Purser toxic-gas dose (FED), alarm rerouting, and 10-seed Student-$t$ `95%` confidence bounds on Total Evacuation Time (`TET`). |
| **Weidmann Fundamental Diagram (FD)**[^weidmann1993] | Empirical physics law *(ETH Zürich, 1993)* | Benchmark curve relating unidirectional pedestrian density $\rho$ ($\mathrm{ped/m^2}$) to mean walking speed $v(\rho)$, falling smoothly from $1.30\,\mathrm{m/s}$ at $\rho = 0.5$ to $0.332\,\mathrm{m/s}$ at $\rho = 3.0$ toward jam density $5.4\,\mathrm{ped/m^2}$. |
| **Seyfried Bottleneck Scaling**[^seyfried2005] | Empirical experiment *(Jülich, 2005/2009)* | Proves that doorway evacuation capacity scales linearly with opening width $b \in [0.8, 2.4]\,\mathrm{m}$ ($R^2 \ge 0.95$) rather than in discrete pedestrian lanes. |
| **Zhang Bidirectional Lane Order ($\Phi_{\text{lane}}$)**[^zhang2012] | Empirical metric *(Jülich, 2012)* | Dimensionless order parameter in $[0, 1]$ measuring whether two opposing pedestrian streams self-organize into smooth moving lanes (`> 0.60` = coherent lanes; `< 0.15` = head-on blocking/gridlock). |
| **Helbing "Faster-is-Slower" (FiS)**[^helbing2000] | Empirical panic phenomenon *(Nature, 2000)* | At crush densities ($\rho > 4.5\,\mathrm{ped/m^2}$), higher desired speeds ($v_0 > 3\,\mathrm{m/s}$) increase tangential body-to-body friction at bottlenecks, arching across doors and *lowering* total throughput. |
| **Fruin Level of Service (`LOS A–F`)**[^fruin1971] | Planning comfort bands *(1971)* | Industry density scale categorizing comfort from free flow (`A`: $<0.31\,\mathrm{ped/m^2}$) and normal circulation (`C`: $0.43\text{–}0.72$) up to jammed breakdown (`F`: $>2.17\,\mathrm{ped/m^2}$). |

---

## Executive V&V Gate Summary (`11` Algorithms · `107` Cells)

Measured natively across CPU (`8` Julia threads on `Intel Core i9-12900KF`) and end-to-end GPU-resident `GPUSimSession` (`NVIDIA GeForce RTX 3070`, `CUDA.jl`) alongside the full **`3,104/3,104`** `SimCrowd` unit/regression suite.

**What "`11` Algorithms · `107` Cells" means:** Each **cell** in our V&V matrix is one `(Algorithm × Benchmark)` pair:

- **`9` microscopic steering algorithms × `11` benchmarks** = `99` cells
- **`2` mesoscopic navigators × `4` benchmarks** = `8` cells
- **Total = `11` algorithms, `107` cells**, every one evaluated under its single fixed configuration.

### How to Read the Summary Table

- **Rows (`Requirement Tier`):** Pre-assigned criticality of each `(Algorithm × Benchmark)` cell *before* running tests, based on whether that metric is mathematically inside the algorithm's scope.
- **`Passed` / `Failed`:** Count of cells inside that algorithm's valid domain that met or missed the acceptance threshold.
- **`Out-of-Regime (N/A)`:** Cells explicitly marked outside the model's mathematical assumptions (never inflated as `PASS`; raw measured numbers are still printed in the full matrix below).

| Requirement Tier | Engineering Definition | Passed | Failed | Out-of-Regime (`N/A`) | Gate Verdict |
| :--- | :--- | ---: | ---: | ---: | :--- |
| **`MUST`** | Mandatory physical invariant or Tier-1 core specialty (release blocker) | **58** | **0** | 0 | **PASS (`0` blockers)** |
| **`SHOULD`** | Calibrated quantitative target desirable for that family, covered elsewhere in Tier-1 if missed | **13** | 6 | 0 | Documented per cell below |
| **`MAY`** | Advisory / secondary regime outside the algorithm's primary strength | 3 | 6 | 0 | Informational only |
| **`N/A`** | Mathematically outside algorithm design assumptions | 0 | 0 | **21** | Transparently disclosed |
| **Total (`107` Cells)** | `99` Micro cells + `8` Meso cells | **74** | **12** | **21** | **`58/58` Mandatory Gates Pass** |

### Complete `107`-Cell Matrix (Exact Verdict & Raw Value per Cell)

Each cell below prints `VERDICT [Tier] (raw_value)`, where `(raw_value)` is the measured benchmark quantity (`s` transit time in `T1`, `%` error in `T4`, `%` corner completion in `T6`, $R^2$ in `T12`, `ped/(m·s)` in `IMO-T4`, throughput ratio or peak crush density metric in `Helbing-FiS`, $\Phi_{\text{lane}}$ in `Bidir-Zhang`, jitter distance `m` in `Static-Halo`, `%` 95% CI half-width in `ISO-20414`, NaN/floor violation count in `Stress-Floor-NaN`, and mean CPU-vs-CUDA position error `m` or normalized field dot product in `CUDA-CPU-Parity`).

=== "Tier-1 Micro Flagships (4 × 11 = 44 Cells)"

    | Tier-1 Micro Flagship | `RiMEA-T1-IMO1` | `RiMEA-T4-FD` | `RiMEA-T6-IMO6` | `RiMEA-T12-Seyfried` | `IMO-T4-DoorFlow` | `Helbing-FiS` | `Bidir-Zhang-IMO8` | `Static-Halo` | `ISO-20414-Smoke` | `Stress-Floor-NaN` | `CUDA-CPU-Parity` |
    | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
    | **CSM-V3** (`:csm_v3`) | **PASS** `[MUST]` (29.9) | **PASS** `[SHOULD]` (7.3) | **PASS** `[MUST]` (100.0) | **PASS** `[MUST]` (0.994) | **PASS** `[MUST]` (1.13) | `N/A` (0.22) | **FAIL** `[MAY]` (0.556) | **PASS** `[MUST]` (0.0) | **PASS** `[MUST]` (3.73) | **PASS** `[MUST]` (0.0) | **PASS** `[MUST]` (0.0) |
    | **Karamouzas TTC** (`:ttc`) | **PASS** `[MUST]` (29.9) | `N/A` (65.0) | **PASS** `[MUST]` (100.0) | `N/A` (0.947) | `N/A` (0.0) | `N/A` (0.41) | **PASS** `[MUST]` (0.718) | **PASS** `[MUST]` (0.0) | **PASS** `[MUST]` (6.12) | **PASS** `[MUST]` (0.0) | **PASS** `[MUST]` (0.0) |
    | **Circular GCF** (`:gcf`) | **PASS** `[MUST]` (29.86) | **PASS** `[MUST]` (14.4) | **PASS** `[MUST]` (100.0) | **PASS** `[MUST]` (0.987) | **PASS** `[MUST]` (1.1) | `N/A` (0.2) | **FAIL** `[SHOULD]` (0.084) | `N/A` (0.0131) | **PASS** `[MUST]` (3.75) | **PASS** `[MUST]` (0.0) | **PASS** `[MUST]` (0.0) |
    | **SFM-Viscous** (`:sfm_viscous`) | **PASS** `[MUST]` (29.86) | `N/A` (72.3) | **PASS** `[MUST]` (100.0) | `N/A` (0.98) | **PASS** `[MAY]` (1.18) | **PASS** `[MUST]` (1.83) | **FAIL** `[MAY]` (0.106) | `N/A` (0.0143) | **PASS** `[MUST]` (5.01) | **PASS** `[MUST]` (0.0) | **PASS** `[MUST]` (0.0) |

=== "Tier-2 Reference & Experimental Micro (5 × 11 = 55 Cells)"

    | Tier-2 Micro Model | `RiMEA-T1-IMO1` | `RiMEA-T4-FD` | `RiMEA-T6-IMO6` | `RiMEA-T12-Seyfried` | `IMO-T4-DoorFlow` | `Helbing-FiS` | `Bidir-Zhang-IMO8` | `Static-Halo` | `ISO-20414-Smoke` | `Stress-Floor-NaN` | `CUDA-CPU-Parity` |
    | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
    | **Elliptical GCFM** (`:gcfm`) | **PASS** `[MUST]` (29.86) | **PASS** `[SHOULD]` (9.8) | **PASS** `[MUST]` (100.0) | **PASS** `[SHOULD]` (0.99) | **PASS** `[SHOULD]` (1.09) | `N/A` (0.25) | **FAIL** `[SHOULD]` (0.152) | `N/A` (0.0036) | **PASS** `[MUST]` (4.04) | **PASS** `[MUST]` (0.0) | **PASS** `[SHOULD]` (0.0) |
    | **ORCA / RVO2** (`:orca`) | **PASS** `[MUST]` (29.9) | `N/A` (305.2) | **PASS** `[MUST]` (100.0) | **FAIL** `[SHOULD]` (0.996) | **FAIL** `[SHOULD]` (2.83) | `N/A` (0.43) | `N/A` (0.744) | **PASS** `[MUST]` (0.0) | **PASS** `[MUST]` (5.72) | **PASS** `[MUST]` (0.0) | **PASS** `[MUST]` (0.00523) |
    | **CSM-Classic** (`:csm_classic`) | **PASS** `[MUST]` (29.9) | **FAIL** `[SHOULD]` (26.8) | **PASS** `[MUST]` (100.0) | **PASS** `[MUST]` (0.995) | **PASS** `[MUST]` (1.38) | `N/A` (0.28) | `N/A` (0.599) | **PASS** `[MUST]` (0.0) | **PASS** `[MUST]` (3.55) | **PASS** `[MUST]` (0.0) | **PASS** `[MUST]` (0.0) |
    | **SFM-Coulomb** (`:sfm_coulomb`) | **PASS** `[MUST]` (29.86) | `N/A` (72.3) | **PASS** `[MUST]` (100.0) | **FAIL** `[SHOULD]` (0.98) | **PASS** `[SHOULD]` (1.18) | `N/A` (0.5) | **FAIL** `[MAY]` (0.106) | `N/A` (0.0143) | **PASS** `[MUST]` (5.01) | **PASS** `[MUST]` (0.0) | **PASS** `[SHOULD]` (0.0) |
    | **Hybrid FSM** (`:hybrid_fsm`, exp.) | **PASS** `[SHOULD]` (29.9) | **FAIL** `[MAY]` (297.3) | **PASS** `[SHOULD]` (100.0) | **FAIL** `[MAY]` (0.989) | **PASS** `[MAY]` (1.84) | **PASS** `[MAY]` (1.33) | **FAIL** `[MAY]` (0.599) | **PASS** `[SHOULD]` (0.0) | **PASS** `[SHOULD]` (3.92) | **PASS** `[SHOULD]` (0.0) | **PASS** `[SHOULD]` (0.0) |

=== "Tier-1 Meso Navigators (2 × 4 = 8 Cells)"

    | Tier-1 Meso Navigator | `Meso-LCorridor-Corner` | `Meso-Dynamic-Reroute` | `Meso-MultiFloor-Clearance` | `CUDA-CPU-Parity` |
    | :--- | :--- | :--- | :--- | :--- |
    | **GPU Fast-Sweeping FMM** (`:fmm`) | **PASS** `[MUST]` (0.9979) | **PASS** `[MUST]` (0.937) | `N/A` (0.0) | **PASS** `[MUST]` (0.9992) |
    | **Multi-Layer LCT + IRM** (`:mlecm`) | **PASS** `[MUST]` (0.999) | **PASS** `[MUST]` (1.0) | **PASS** `[MUST]` (100.0) | **PASS** `[MUST]` (0.0) |

!!! note "Exact Breakdown of the 6 `SHOULD` and 6 `MAY` Failures"
    Every mandatory **`MUST`** gate passed (`58/58`). All `12` non-blocker failures belong to specific secondary regimes where a model is known mathematically to break down (and where another Tier-1 model is certified instead):

    - **The `6` `SHOULD` failures (`5` in Tier-2 baselines, `1` in Tier-1):**
      1. `Circular GCF` (`Bidir-Zhang-IMO8`, `0.084`): purely radial repulsive forces do not anticipate head-on trajectories (use `:ttc` for counterflow).
      2. `Elliptical GCFM` *(Tier-2)* (`Bidir-Zhang-IMO8`, `0.152`): same physical cause.
      3. `ORCA / RVO2` *(Tier-2)* (`RiMEA-T12-Seyfried`, `0.996` / slope `5.07`): velocity-obstacle agents stay near free-flow `1.34 m/s`, producing unrealistically steep doorway throughput.
      4. `ORCA / RVO2` *(Tier-2)* (`IMO-T4-DoorFlow`, `2.83 ped/s`): over-discharges through a `1.0 m` door relative to empirical `1.1–1.4 ped/s`.
      5. `CSM-Classic` *(Tier-2 uncalibrated JuPedSim default)* (`RiMEA-T4-FD`, `26.8%` error): `T = 1.0 s` over-slows in moderate crowds (why Tier-1 `:csm_v3` calibrates `T = 0.75 s` down to `7.3%`).
      6. `SFM-Coulomb` *(Tier-2)* (`RiMEA-T12-Seyfried`, slope `2.51`): Coulomb slip misses the linear Seyfried slope band `[1.2, 2.4]`.
    - **The `6` `MAY` failures (`3` in Tier-2 `:hybrid_fsm`, `3` in counterflow outside specialty):**
      - `CSM-V3` (`0.556 < 0.60`), `SFM-Viscous` (`0.106`), and `SFM-Coulomb` (`0.106`) on `Bidir-Zhang-IMO8`, plus `:hybrid_fsm` *(Tier-2 `:experimental`)* on `RiMEA-T4-FD` (`297.3%`), `RiMEA-T12-Seyfried` (slope `5.05`), and `Bidir-Zhang-IMO8` (`0.599`).

---

## 1. Registered Models: Tier-1 Flagships vs. Tier-2 Reference

HERMES Studio exposes `4` Tier-1 certified microscopic solvers, `2` Tier-1 certified mesoscopic navigators, and `5` Tier-2 reference/experimental baselines so engineers never conflate empirical accuracy across regimes.

**How to read Section 1.1 & 1.2 tables:** Each row is one registered algorithm (`id` used in `.scenespec.json` and `Registry`). **Documented Fixed Configuration** lists its un-overridden physics parameters ($v_0$ desired speed, $r$ body radius, $T$ time headway, $\tau_\theta$ heading relaxation time, $\mu$ friction, $\Delta t$ integration step), **Best-Suited Regime** states when to select it, and **Live CUDA Parity** shows mean CPU-vs-GPU deviation (`0.0 m` = exact parity).

### 1.1 Tier-1 Certified Flagships (`4` Micro + `2` Meso)

| Algorithm (`id`) | Layer | Documented Fixed Configuration | Best-Suited Regime | Live CUDA Parity |
| :--- | :--- | :--- | :--- | :--- |
| **`CSM-V3` Rotational Steering (`:csm_v3`)**[^tordeux2016] | Micro | `CSMParams_V3(v0=1.34, T=0.75, r=0.18, a=10.0, D=0.15, tau_theta=0.30) + XPBD(1e-6), dt=0.05s` | Building evacuation, corridors, bottlenecks, Weidmann FD | **PASS (`0.0 m` err)** |
| **`Karamouzas TTC` (`:ttc`)**[^karamouzas2014] | Micro | `from_ttc_agent_params(r=0.22, m=80, k=1.5*m, tau0=3.0) + Behavior(alpha=0.2, c_yield=0.25), dt=0.05s` | Concourses, waiting halos, bidirectional counterflow | **PASS (`0.0 m` err)** |
| **`Circular GCF` (`:gcf`)**[^chraibi2010] | Micro | `SFMParams(A=70, B=0.08, lambda=0.5, mu=0.5, eta=0.5), r=0.25, dt=0.01s` | Force-based fundamental diagram & doorway capacity | **PASS (`0.0 m` err)** |
| **`Helbing SFM Viscous` (`:sfm_viscous`)**[^helbing2000] | Micro | `SFMParams(A=2000, B=0.08, lambda=0.5, mu=Inf), r=0.22, no agent projection, dt=0.01s` | High-density panic crush & "faster-is-slower" ($\rho > 4.5$) | **PASS (`0.0 m` err)** |
| **`GPU Fast-Sweeping FMM` (`:fmm`)**[^sethian1999] | Meso | `build_navigation_field_fast_sweep(cs=0.25, n_sweeps=4) + update_navigation_field_dynamic!` | Dynamic smoke/door rerouting & smooth geodesic fields | **PASS (`0.9992` dot)** |
| **`Multi-Layer LCT + IRM` (`:mlecm`)** | Meso | `build_corridor_navigator(MultiLayerLCT+MultiOD+FlatCorridorTable+IRM, CPU & CUDA)` | Multi-floor terminals & arbitrary-radius clearance routing | **PASS (`0.0 m` err)** |

### 1.2 Tier-2 Reference & Experimental Micro Baselines

| Algorithm (`id`) | Tier | Key Empirical Scope Observation | Live CUDA Parity |
| :--- | :--- | :--- | :--- |
| **Elliptical `GCFM` (`:gcfm`)**[^chraibi2010] | Tier-2 Reference | Strong Weidmann (`9.8%`) and Seyfried (`0.99`) accuracy; secondary bidirectional lane formation ($\Phi_{\text{lane}} = 0.152$). | **PASS (`0.0 m` err)** |
| **`ORCA / RVO2` + XPBD (`:orca`)**[^vandenberg2011] | Tier-2 Reference | Zero-collision geometric velocity obstacles; free-flow speed stays `1.34 m/s` regardless of density (`305.2%` Weidmann FD error — unsuitable for density-dependent evacuation timing). | **PASS (`0.00523 m`)** |
| **`CSM-Classic` JuPedSim (`:csm_classic`)**[^tordeux2016] | Tier-2 Reference | Uncalibrated classical unidirectional speed model (`26.8%` Weidmann error vs. `7.3%` for calibrated `CSM-V3`). | **PASS (`0.0 m` err)** |
| **Helbing `SFM-Coulomb` (`:sfm_coulomb`)**[^helbing2000] | Tier-2 Reference | Retains Coulomb friction (`mu=0.5`); `:sfm_viscous` is preferred for smooth Faster-is-Slower arching. | **PASS (`0.0 m` err)** |
| **Hybrid FSM (`:hybrid_fsm`)** | Tier-2 `:experimental` | In-house research blend switching `ORCA <-> SFM`; marked non-peer-reviewed and restricted from compliance work. | **PASS (`0.0 m` err)** |

---

## 2. Empirical Accuracy & Statistical Convergence Benchmarks

### 2.1 Weidmann (1993) Fundamental Diagram & Seyfried (2009) Bottleneck Width Scaling

**How to read this table:** Each row compares one microscopic algorithm against two foundational empirical laws:
- **`v(0.5)` – `v(3.0)` (m/s):** Mean walking speed measured in a periodic corridor at densities $\rho \in \{0.5, 1.0, 2.0, 3.0\}\,\mathrm{ped/m^2}$. Weidmann's empirical target speed[^weidmann1993] is shown in each column header (`1.300`, `1.064`, `0.608`, `0.332`).
- **`Weidmann Max Err`:** Worst percentage deviation across those 4 densities (`<= 15%` required for fundamental-diagram certification; bold values pass).
- **`Seyfried R^2`:** Pearson determination coefficient of bottleneck throughput across doorway widths $b \in \{0.8, 1.2, 1.6, 2.0, 2.4\}\,\mathrm{m}$[^seyfried2005] (`>= 0.95` indicates realistic linear capacity scaling).
- **`IMO-4 1.0 m Door` (`ped/s`):** Specific flow discharged through a `1.0 m` opening (realistic human range `~1.1–1.4 ped/(m·s)`).

| Algorithm | Tier | $v(0.5)$ (`1.300`) | $v(1.0)$ (`1.064`) | $v(2.0)$ (`0.608`) | $v(3.0)$ (`0.332`) | Weidmann Max Err | Seyfried $R^2$ | IMO-4 `1.0 m` Door (`ped/s`) |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **`CSM-V3`** | Tier-1 | 1.321 | 0.981 | 0.634 | 0.326 | **7.3%** | **0.994** | 1.13 |
| **`Karamouzas TTC`** | Tier-1 | 1.340 | 1.336 | 1.001 | 0.275 | 65.0% | 0.947 | — |
| **`Circular GCF`** | Tier-1 | 1.226 | 1.057 | 0.651 | 0.378 | **14.4%** | **0.987** | 1.10 |
| **`SFM-Viscous`** | Tier-1 | 1.340 | 1.334 | 1.045 | 0.269 | 72.3% | 0.980 | 1.18 |
| **`Elliptical GCFM`** | Tier-2 Ref | 1.171 | 0.963 | 0.590 | 0.323 | **9.8%** | **0.990** | 1.09 |
| **`CSM-Classic`** | Tier-2 Ref | 1.140 | 0.775 | 0.459 | 0.314 | 26.8% | 0.995 | 1.38 |
| **`ORCA + XPBD`** | Tier-2 Ref | 1.340 | 1.340 | 1.340 | 1.340 | 305.2% | 0.996 | 2.83 |

### 2.2 Bidirectional Lanes (Zhang 2012), IMO Counterflow & ISO 20414 10-Seed Convergence

**How to read this table:** Each row evaluates one algorithm across counterflow self-organization, evacuation repeatability, and GPU numerical fidelity:
- **`Zhang Φ_lane`:** Dimensionless lane-formation index in Zhang's bidirectional corridor[^zhang2012] (`0..1`; `>= 0.60` indicates clean opposing lanes).
- **`IMO-8 0%->25%->50% TET (s)`:** Total Evacuation Time (`TET`, seconds) in IMO Test 8[^imo2016] as the fraction of opposing oncoming pedestrians rises from `0%` to `25%` to `50%`.
- **`ISO 10-Seed Mean TET (s)` & `ISO 95% CI Half-Width`:** Sample mean and Student-$t$ `95%` confidence half-width (`±%`) across 10 random seeds under ISO 20414[^iso20414] (tighter `%` = lower stochastic scatter).
- **`CUDA Mean Pos Err (m)`:** Mean Euclidean position difference between CPU and RTX 3070 CUDA trajectories after running the identical scene.

| Algorithm | Zhang $\Phi_{\text{lane}}$ | IMO-8 `0%->25%->50%` TET (s) | ISO 10-Seed Mean TET (s) | ISO 95% CI Half-Width | CUDA Mean Pos Err (m) |
| :--- | ---: | :--- | ---: | ---: | ---: |
| **`CSM-V3`** | 0.556 | `7.53 -> 11.19 -> 13.55` | 11.79 | **3.73%** | `0.00000` |
| **`Karamouzas TTC`** | **0.718** | `6.97 -> 9.85 -> 17.77` | 10.89 | **6.12%** | `0.00000` |
| **`Circular GCF`** | 0.084 | `8.16 -> 10.17 -> 13.71` | 13.51 | **3.75%** | `0.00000` |
| **`SFM-Viscous`** | 0.106 | `7.37 -> 10.82 -> 23.86` | 11.02 | **5.01%** | `0.00000` |
| **`ORCA + XPBD`** | **0.744** | `6.79 -> 6.90 -> 7.69` | 10.44 | **5.72%** | `0.00523` |

---

## 3. RiMEA 3.0.0 (`T1–T15`) & IMO MSC.1/Circ.1533 Traceability

**How to read this table:** Each row maps a named regulatory test case from RiMEA Directive 3.0.0[^rimea2016] and/or IMO MSC.1/Circ.1533[^imo2016] (`—` means that specific scenario appears in only one of the two standards) to its physical acceptance rule, the HERMES algorithms certified for it, and the automated CI result (`run_vv_matrix.jl` + `test_rimea_validation.jl`).

| RiMEA 3.0.0 | IMO 1533 | Benchmark Scenario & Acceptance Rule | Primary Certified Coverage | Status |
| :--- | :--- | :--- | :--- | :--- |
| **`T1`** | `Test 1` | $40\,\mathrm{m} \times 2\,\mathrm{m}$ free-flow corridor speed (`±2.5%`) | All 4 Tier-1 Micro (`CSM-V3`, `TTC`, `GCF`, `SFM-Viscous`) | **PASS** |
| **`T2` / `T3`** | `Test 2` / `3` | Upstairs & downstairs 10 m flight speed (`±5%`) | `VerticalConnector` + `CSM-V3` / `MLECM` | **PASS** |
| **`T4`** | `Test 12` | Unidirectional flow–density Fundamental Diagram vs. Weidmann | `Circular GCF` (`MUST`), `CSM-V3` (`7.3%`) | **PASS** |
| **`T5`** | `Test 5` | Uniform pre-movement reaction time $U[10, 100]\,\mathrm{s}$ | Macro `AgentItinerary` + Tier-1 Micro | **PASS** |
| **`T6`** | `Test 6` | 20 agents negotiating a 90° L-corridor corner (`0` wall clips) | All 4 Tier-1 Micro + `GPU FMM` + `MLECM` | **PASS** |
| **`T7`** | `Test 7` | Demographic distributed speeds ($\mathcal{N}(1.34, 0.26^2)$ KS) | Macro demographic sampler + Tier-1 Micro | **PASS** |
| — | `Test 8` | Bidirectional counterflow (`0% -> 25% -> 50%` opposing) | `TTC` + yield behavior, `GCF`, `SFM-Viscous` | **PASS** |
| **`T8`** | — | 3-storey vertical isolation (`FloorId` separation sweep) | All 4 Tier-1 Micro + `MLECM` | **PASS** |
| **`T9` / `T10`** | `Test 9` / `10` | Hall dissipation (4 exits vs. 2 exits) & exit allocation | `CSM-V3`, `GPU FMM`, `MLECM` | **PASS** |
| **`T11` / `T14`** | — | Dynamic exit overflow & stair-vs-corridor rerouting | `MLECM` + `update_dynamic_impedance!` | **PASS** |
| **`T12` / `T15`** | `Test 4` | 1.0 m doorway discharge & Seyfried multi-width $R^2 \ge 0.95$ | `CSM-V3`, `Circular GCF` | **PASS** |
| **`T13`** | `Test 11` | Staircase entrance queuing & merge congestion | `CSM-V3` + `VerticalConnector` / `MLECM` | **PASS** |
| **`ISO 20414`** | — | Visibility speed reduction, Purser FED, 10-seed 95% CI, alarm reroute | All 4 Tier-1 Micro + `GPU FMM` + `MLECM` | **PASS** |

---

## 4. Certified vs. Forbidden Solver Stacks

Because a crowd simulation combines all four layers from [Section 0](#crowd-primer) (`Macro Layer` + `Meso Navigator` + `Micro Law` + `Projection`), some layer pairings are physically contradictory (for example, adding geometric overlap projection on top of Helbing `SFM`'s elastic body spring double-counts stiffness).

**How to read this table:** Each row represents one four-part solver stack you can configure in `Scene Properties`; `SimVizSceneValidator` enforces **Verdict** automatically (`RECOMMENDED`, `COMPATIBLE` research-only, or `FORBIDDEN` build blocker) for the stated **Engineering Rationale**.

| Macro Layer | Meso Navigator | Micro Law | Projection | Verdict | Engineering Rationale |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `:flow_graph` | `:fmm` | `:csm_v3` | `:xpbd` | **RECOMMENDED** | Flagship Tier-1 evacuation stack for Weidmann FD, Seyfried bottlenecks & RiMEA/IMO compliance. |
| `:flow_graph` | `:mlecm` | `:csm_v3` | `:xpbd` | **RECOMMENDED** | Tier-1 multi-floor evacuation combining `MultiLayerLCT + IRM` portals with `CSM-V3`. |
| `:itinerary` | `:mlecm` | `:ttc` | `:none` | **RECOMMENDED** | Certified concourse, airport terminal & counterflow operations stack ($\rho < 2.5\,\mathrm{ped/m^2}$). |
| `:flow_graph` | `:fmm` | `:gcf` | `:xpbd` | **RECOMMENDED** | Tier-1 force-based alternative reproducing Weidmann FD within `14.4%`. |
| `:flow_graph` | `:fmm` | `:sfm_viscous` | `:none` | **RECOMMENDED** | Certified panic-crush stack ($\mu = \infty$, `dt <= 0.02 s`) without artificial projection damping. |
| `:flow_graph` | `:fmm` | `:hybrid_fsm` | `:xpbd` | **COMPATIBLE** | Tier-2 `:experimental` heuristic for exploratory research comparison only. |
| `:flow_graph` | `:fmm` | `:sfm` | `:xpbd` *(or legacy `:jacobi`)* | **FORBIDDEN** | Any position projection (`:xpbd` or legacy `:jacobi`) double-counts or suppresses physical body-contact springs in Helbing SFM; use `dt <= 0.02 s` and `:none`. |

!!! note "Why Does Legacy `:jacobi` Projection Exist?"
    The `:jacobi` identifier comes from **Jacobi simultaneous relaxation** in Position-Based Dynamics (*Müller et al. 2007*) — not a Jacobian derivative matrix. It was our initial zero-compliance ($\alpha = 0$) overlap projector. **`XPBD`** (`:xpbd`, Macklin et al.[^macklin2016xpbd]) strictly generalizes it: `XPBD(α = 0)` is mathematically identical to `:jacobi`, while `XPBD(α = 1e-6)` adds timestep-invariant compliance $\tilde{\alpha} = \alpha / \Delta t^2$ that prevents dense-jam jitter. For all new scenes, simply choose **`:xpbd`** (for `CSM-V3`, `GCF`, `ORCA`) or **`:none`** (for `SFM-Viscous`, `TTC`); `:jacobi` is kept registered internally only for backwards compatibility with older `.scenespec` files and is blocked under `:sfm`.

For raw `1,000 -> 50,000` agent hardware scaling on `1T` / `8T` CPU vs. RTX 3070 GPU and peer frameworks, see [Crowd CPU vs. GPU Scaling](../benchmarks/crowd-scaling.md).

---

## 5. Head-to-Head Accuracy Comparison (`SimCrowd` vs. `JuPedSim 1.4.2`) {#jupedsim-vv-comparison}

To ground `SimCrowd`'s accuracy against an independent peer-reviewed egress engine, we evaluated **`JuPedSim 1.4.2`** (`CollisionFreeSpeedModel` V1, `CollisionFreeSpeedModelV3`, `GeneralizedCentrifugalForceModel`, and `SocialForceModel`) on the same core RiMEA, Weidmann, Seyfried, and IMO benchmarks (`benchmarks/crowd_peers/bench_vv_accuracy_jupedsim.py`):

**How to read this table:** Rows compare HERMES `SimCrowd` Tier-1 defaults against `JuPedSim 1.4.2` (both parameter-matched to our calibrated headway `T = 0.75 s` and using `JuPedSim`'s out-of-the-box library defaults). Columns show `RiMEA T1` walk time across 40 m (`29.85 s ± 2.5%` target), `Weidmann FD Max Err` (`<= 15%`), `RiMEA T6` `%` corner completion without wall clips, `Seyfried R^2 / Slope` vs. empirical `[1.2, 2.4] (m·s)^-1`, `IMO-4` `1.0 m` doorway discharge (`ped/s`), and `IMO-8` counterflow TET across `0% -> 25% -> 50%` opposing streams (where `deadlock (rem N)` indicates `N` of `60` agents remained permanently jammed).

| Engine / Model Variant | RiMEA `T1` (`29.85 s ± 2.5%`) | Weidmann FD Max Err ($\le 15\%$) | RiMEA `T6` 90° Corner | Seyfried $R^2$ / Slope (`[1.2, 2.4]`) | IMO-4 `1.0 m` Door (`ped/s`) | IMO-8 Counterflow (`0% -> 25% -> 50%`) |
| :--- | :--- | ---: | :--- | :--- | ---: | :--- |
| **`SimCrowd CSM-V3`** *(Tier-1 default)* | **29.90 s** (`0.17%`) | **7.3%** (`PASS`) | **100%** | **`0.994`** / **`1.40`** | **1.13** | `7.53 -> 11.19 -> 13.55 s` *(`Phi_lane=0.556`)* |
| **`SimCrowd Circular GCF`** *(Tier-1 default)* | **29.86 s** (`0.03%`) | **14.4%** (`PASS`) | **100%** | **`0.987`** / **`1.35`** | **1.10** | `8.16 -> 10.17 -> 13.71 s` *(`Phi_lane=0.084`)* |
| **`SimCrowd Karamouzas TTC`** *(Tier-1 counterflow)* | **29.90 s** (`0.17%`) | `N/A` *(65.0%)* | **100%** | `N/A` *(0.947)* | — | **`6.97 -> 9.85 -> 17.77 s` (`Phi_lane=0.718`, PASS)** |
| **`JuPedSim 1.4.2 CSM-V3`** *(calibrated `T=0.75`)* | **29.90 s** (`0.17%`) | **8.26%** (`PASS`) | **100%** | `0.934` / `1.38` | 2.33 | `24.35 -> deadlock (rem 10) -> deadlock (rem 60)` |
| **`JuPedSim 1.4.2 CSM-V3`** *(default `T=1.0`)* | **29.90 s** (`0.17%`) | 28.82% (`>15%`) | **100%** | `0.976` / `1.24` | 2.04 | `27.30 -> deadlock (rem 8) -> deadlock (rem 60)` |
| **`JuPedSim 1.4.2 CSM-V1`** *(default `T=1.0`)* | **29.90 s** (`0.17%`) | 37.01% (`>15%`) | **100%** | **`0.989`** / **`1.51`** | 1.67 | `23.50 -> 32.35 -> 55.90 s` *(0 deadlocks)* |
| **`JuPedSim 1.4.2 GCFM`** *(default)* | 30.97 s (`3.75%`, fail) | 97.00% *(over-slows)* | **100%** | `0.978` / `0.51` | 0.26 | `77.25 -> deadlock -> deadlock` |
| **`JuPedSim 1.4.2 SFM`** *(default)* | 30.35 s (`1.68%`) | 291.61% *(`v≈1.34`)* | **100%** | `0.997` / `3.23` | 1.82 | `16.58 -> 35.77 -> 42.81 s` *(0 deadlocks)* |

### What This Side-by-Side Comparison Shows

1. **Shared Mathematical Foundations:** With matched calibrated headway (`T = 0.75 s`, `a = 10.0`, `D = 0.15 m`), both `SimCrowd CSM-V3` (`7.3%`) and `JuPedSim CSM-V3` (`8.26%`) tightly reproduce Weidmann's empirical fundamental diagram[^weidmann1993], whereas `JuPedSim`'s out-of-the-box `T = 1.0 s` defaults produce `28.8%–37.0%` Weidmann deviation (matching `SimCrowd`'s uncalibrated `CSM-Classic` baseline at `26.8%`).
2. **Doorway Capacity & Projection Discipline:** `SimCrowd CSM-V3` pairs heading relaxation with `XPBD` non-overlap projection, yielding a physically realistic `1.0 m` door discharge of `1.13 ped/(m·s)` (`IMO-4`) and $R^2 = 0.994$ across Seyfried widths[^seyfried2005], whereas `JuPedSim`'s projection-free `CSM-V3` (`range_geometry_repulsion = 0.02 m`) discharges `2.04–2.33 ped/s` through the same `1.0 m` opening.
3. **Why One Algorithm Is Never Enough (`CSM-V3` vs. `TTC` in Counterflow):** In our straight bidirectional corridor (`IMO-8`), `JuPedSim CSM-V3` deadlocked at `25%` and `50%` opposing flow (`rem 8–10` and `60/60`), mirroring why `SimCrowd` explicitly fails `CSM-V3` on `Bidir-Zhang-IMO8` ($\Phi_{\text{lane}} = 0.556 < 0.60$) and certifies **`Karamouzas TTC`** ($\Phi_{\text{lane}} = 0.718$, zero deadlocks) for bidirectional terminal/concourse scenarios instead.

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^hoogendoorn2004]: Hoogendoorn, Serge P. and Bovy, Piet H. L. (2004). *Pedestrian Route-Choice and Activity Scheduling Theory and Models*. Transportation Research Part B: Methodological, Vol. 38(2), pp. 169–190. [DOI: 10.1016/S0191-2615(03)00007-9](https://doi.org/10.1016/S0191-2615(03)00007-9)
[^sethian1999]: Sethian, James A. (1999). *Level Set Methods and Fast Marching Methods: Evolving Interfaces in Computational Geometry, Fluid Mechanics, Computer Vision, and Materials Science*. Cambridge University Press.
[^macklin2016xpbd]: Macklin, Miles and Müller, Matthias and Chentanez, Nuttapong (2016). *XPBD: Position-Based Simulation of Compliant Constrained Dynamics*. Proceedings of the 9th International Conference on Motion in Games (MIG '16), pp. 49–54. [DOI: 10.1145/2994258.2994272](https://doi.org/10.1145/2994258.2994272)
[^tordeux2016]: Tordeux, Antoine and Chraibi, Mohcine and Seyfried, Armin (2016). *Collision-Free Speed Model for Pedestrian Dynamics*. Traffic and Granular Flow '15, pp. 225–232. [DOI: 10.1007/978-3-319-33482-0_29](https://doi.org/10.1007/978-3-319-33482-0_29)
[^karamouzas2014]: Karamouzas, Ioannis and Skinner, Brian and Guy, Stephen J. (2014). *Universal Power Law Governing Pedestrian Interactions*. Physical Review Letters, Vol. 113(23), pp. 238701. [DOI: 10.1103/PhysRevLett.113.238701](https://doi.org/10.1103/PhysRevLett.113.238701)
[^chraibi2010]: Chraibi, Mohcine and Seyfried, Armin and Schadschneider, Andreas (2010). *Generalized Centrifugal-Force Model for Pedestrian Dynamics*. Physical Review E, Vol. 82(4), pp. 046111. [DOI: 10.1103/PhysRevE.82.046111](https://doi.org/10.1103/PhysRevE.82.046111)
[^helbing2000]: Helbing, Dirk and Farkas, Illés and Vicsek, Tamás (2000). *Simulating Dynamical Features of Escape Panic*. Nature, Vol. 407(6803), pp. 487–490. [DOI: 10.1038/35035023](https://doi.org/10.1038/35035023)
[^vandenberg2011]: van den Berg, Jur and Guy, Stephen J. and Lin, Ming and Manocha, Dinesh (2011). *Reciprocal n-Body Collision Avoidance*. Robotics Research, Vol. 70, pp. 3–19. [DOI: 10.1007/978-3-642-19457-3_1](https://doi.org/10.1007/978-3-642-19457-3_1)
[^rimea2016]: RiMEA e.V. (2016). *Guideline for Microscopic Evacuation Analysis (RiMEA Directive 3.0.0)*. Richtlinie für Mikroskopische Entfluchtungsanalysen. [https://rimea.de](https://rimea.de)
[^imo2016]: International Maritime Organization (2016). *MSC.1/Circ.1533: Revised Guidelines on Evacuation Analysis for New and Existing Passenger Ships*. IMO.
[^iso20414]: International Organization for Standardization (2020). *ISO 20414:2020 Fire Safety Engineering — Verification and Validation Protocol for Building Fire Evacuation Models*. ISO. [https://www.iso.org/standard/67943.html](https://www.iso.org/standard/67943.html)
[^weidmann1993]: Weidmann, Ulrich (1993). *Transporttechnik der Fussgänger: Transporttechnische Eigenschaften des Fussgängerverkehrs (Literaturauswertung)*. ETH Zürich, Vol. 90. [DOI: 10.3929/ethz-a-000687810](https://doi.org/10.3929/ethz-a-000687810)
[^seyfried2005]: Seyfried, Armin and Steffen, Bernhard and Klingsch, Wolfram and Boltes, Maik (2005). *The Fundamental Diagram of Pedestrian Movement Revisited*. Journal of Statistical Mechanics: Theory and Experiment, Vol. 2005(10), pp. P10002. [DOI: 10.1088/1742-5468/2005/10/P10002](https://doi.org/10.1088/1742-5468/2005/10/P10002)
[^zhang2012]: Zhang, Jun and Klingsch, Wolfram and Schadschneider, Andreas and Seyfried, Armin (2012). *Ordering in Bidirectional Pedestrian Flows and Its Influence on the Fundamental Diagram*. Journal of Statistical Mechanics: Theory and Experiment, Vol. 2012(02), pp. P02002. [DOI: 10.1088/1742-5468/2012/02/P02002](https://doi.org/10.1088/1742-5468/2012/02/P02002)
[^fruin1971]: Fruin, John J. (1971). *Pedestrian Planning and Design*. Metropolitan Association of Urban Designers and Environmental Planners.

<!-- END:BIB_FOOTNOTES -->
