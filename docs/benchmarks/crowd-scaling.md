# `SimCrowd` CPU vs. GPU & Cross-Library Crowd Benchmarks (`1k -> 50k` Agents)

Every performance figure on this page was **measured directly without extrapolation** at $N \in \{1{,}000,\ 5{,}000,\ 10{,}000,\ 50{,}000\}$ agents under open concourse ($\rho = 0.5\,\mathrm{ped/m^2}$) and dense bottleneck ($\rho = 4.0\,\mathrm{ped/m^2}$) conditions, alongside head-to-head runs against **`JuPedSim 1.4.2`** (C++ core + Python API) and **`Agents.jl v7.1.3`** (Julia) on the exact same workstation.

## Disclosed Test Environment & Methodology

| Component | Verified Specification |
| :--- | :--- |
| **CPU** | `12th Gen Intel(R) Core(TM) i9-12900KF` (`8` Julia threads for `SimCrowd` CPU; `1T` for `Agents.jl`; native C++ backend for `JuPedSim 1.4.2`) |
| **GPU** | `NVIDIA GeForce RTX 3070` (`8 GiB` VRAM, `CUDA v6.3.1` via `KernelAbstractions.jl` + `AcceleratedKernels.jl`) |
| **Julia & Python Peers** | `Julia v1.13.0`, `Agents.jl v7.1.3`, `Python 3.14.4`, `JuPedSim 1.4.2` |
| **GPU Step Pipeline** | Morton `RadixSpatialHash` + single-launch agent reorder + nav driving + model interactions + integration + wall projection + device XPBD (`tolerance = 0`, zero per-step host scatter/gather) |
| **Real-Time Factor (RTF)** | Evaluated against standard microscopic step size $\Delta t = 0.05\,\mathrm{s}$ (`50.0 ms / median_step_ms`) |

!!! info "Key Metrics & Reading Guide (Read Before Scanning Tables)"
    New to crowd simulation layers or model names like `CSM-V3`, `TTC`, `GCF`, `SFM-Viscous`, `XPBD`, `FMM`, or `MLECM`? Start with the [Pedestrian Simulation Primer](../verification/crowd-verification.md#crowd-primer).

    - **Density $\rho$ ($\mathrm{ped/m^2}$):** `0.5` = comfortable open concourse (`Fruin LOS C`); `4.0` = dense shoulder-to-shoulder bottleneck crush (`Fruin LOS F`).
    - **Median Step Time (`ms`) & Real-Time Factor (`RTF`):** `RTF = 50.0 ms / median_step_ms` against a standard $\Delta t = 0.05\,\mathrm{s}$ crowd step. `1.0×` = real time; `11.24×` (`8T` CPU) or `180.7×` (RTX 3070 GPU) means simulating `50,000` people `11×` to `180×` faster than wall-clock time.
    - **Host Alloc / Step:** CPU heap memory allocated per simulation step (`<= 0.1 MB` avoids garbage-collection stutter).
    - **Scope Note:** `SimDES.jl` open-core DES benchmarks live on [Benchmark Methodology & DES Results](index.md); the tables below benchmark HERMES Studio's `SimCrowd` engine alongside peer scripts under `benchmarks/crowd_peers/`.

!!! note "Community Edition (`v0.1.0-beta`) Uses CPU Solvers Only"
    The **Community Edition (`v0.1.0-beta`)** desktop bundle ships **multi-threaded CPU solvers only** (your GPU is used solely for Godot 4 3D viewport rendering). On CPU alone, `SimCrowd CSM-V3` runs `50,000` agents at **`4.45 ms/step` (`11.24×` real time on 8 threads)** — roughly `10×` faster than `JuPedSim 1.4.2`. The **RTX 3070 CUDA** rows below benchmark `SimCrowd`'s GPU kernels slated for upcoming Pro/GPU builds.

---

## 1. Cross-Library Open-Corridor Scaling (`SimCrowd` 1T/8T/GPU vs. `JuPedSim 1.4.2` & `Agents.jl v7.1.3`)

Measured directly on `N ∈ {1,000, 5,000, 10,000, 50,000}` agents at open concourse density ($\rho = 0.5\,\mathrm{ped/m^2}$, $\Delta t = 0.05\,\mathrm{s}$):

- **`Agents.jl v7.1.3` (`StandardABM` + `ContinuousSpace`, 1T CPU):** Single-threaded by design; pairwise exponential collision-avoidance loop via `nearby_agents(..., 2.0)` (no rotational heading relaxation, wall repulsion, or XPBD projection).
- **`JuPedSim 1.4.2` (C++ Core, 1T CPU):** Single-threaded by design; native C++ `CollisionFreeSpeedModel` (`CSM-V1`) and `CollisionFreeSpeedModelV3` (`CSM-V3`) with matching spacing/time-gap (`T = 0.75 s`, `a = 10.0`, `D = 0.15 m`, `v0 = 1.34 m/s`, `r = 0.18 m`).
- **`SimCrowd` (`1T CPU`, `8T CPU` & `RTX 3070 CUDA GPUSimSession`):** Full `CSM-V3` (`+ 2× XPBD`) and `Karamouzas TTC` measured identically at both `1T` (for strict single-thread parity) and `8T` / `CUDA`.

| Engine / Backend | Threads / Device | $N = 1{,}000$ (ms) | $N = 5{,}000$ (ms) | $N = 10{,}000$ (ms) | $N = 50{,}000$ (ms) | `50k` RTF ($\Delta t = 0.05\,\mathrm{s}$) | `50k` Host Alloc / Step |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| **`Agents.jl v7.1.3`** | `1T CPU` *(max)* | 0.670 | 3.411 | 7.388 | 39.147 | `1.28×` | 78.28 MiB |
| **`JuPedSim 1.4.2` (`CSM-V1`)** | `1T C++` *(max)* | 0.990 | 4.579 | 8.798 | 46.614 | `1.07×` | Native C++ heap |
| **`JuPedSim 1.4.2` (`CSM-V3`)** | `1T C++` *(max)* | 1.016 | 4.537 | 8.446 | 43.983 | `1.14×` | Native C++ heap |
| **`SimCrowd TTC`** | `1T CPU` | **0.687** | **2.927** | **5.779** | **27.483** | **`1.82×`** | 14.90 MB |
| **`SimCrowd TTC`** | `8T CPU` | **0.529** | **1.230** | **2.268** | **10.235** | **`4.89×`** | 14.99 MB |
| **`SimCrowd CSM-V3`** | `1T CPU` | **0.468** | **2.148** | **3.900** | **18.760** | **`2.67×`** | **0.02 MB** |
| **`SimCrowd CSM-V3`** | `8T CPU` | **0.506** | **0.757** | **1.277** | **4.448** | **`11.24×`** | **0.08 MB** |
| **`SimCrowd TTC`** | **RTX 3070 CUDA** | **0.142** | **0.160** | **0.172** | **0.306** | **`163.4×`** | **169.3 KB** |
| **`SimCrowd CSM-V3`** | **RTX 3070 CUDA** | **0.138** | **0.143** | **0.179** | **0.277** | **`180.7×`** | **53.4 KB** |

### Single-Thread Parity & Zero-Boxing ECS Wrapper Verification (`1T` / `8T` CPU vs. CUDA)

At `1` CPU thread (`1T`), `SimCrowd CSM-V3` (`18.760 ms`, `0.02 MB/step`) is **`2.34×` faster than `JuPedSim 1.4.2 CSM-V3`** (`43.983 ms`, native 1T C++) and **`2.09×` faster than `Agents.jl v7.1.3`** (`39.147 ms`, `78.28 MiB/step`), while **`SimCrowd CSM-V3` (`8T` CPU, `4.448 ms`)** reaches **`11.24×` real-time** at `50,000` agents on CPU alone—before moving to GPU (`0.277 ms/step` = **`158.8×` faster than `JuPedSim 1.4.2`** and **`141.3×` faster than `Agents.jl v7.1.3`**).

1. **Before vs. After Function-Barrier Optimization:** Initial profiling caught `WeakKeyDict{World, Any}()` context unboxing causing dynamic dispatch inside the `50,000`-entity ECS gather/scatter loops (`82.583 ms / 251.93 MB` `1T`, `70.311 ms / 251.99 MB` `8T`), even though the underlying Morton `RadixSpatialHash` + `compute_csm_kernel!` + `2× XPBD` compute kernels took only `18.90 ms (1T)` / `4.60 ms (8T)` (`0.05 MB`). Adding concrete-typed function barriers (`_update_*_with_ctx!(ctx, ...)`) eliminated that dispatch overhead completely, cutting `CSM-V3` host allocations to **`0.02 MB` (`1T`) / `0.08 MB` (`8T`)** and achieving **`4.4×` (`1T`)** and **`15.8×` (`8T`)** step speedups across the CPU solvers.
2. **Why `Agents.jl` Allocates More (`78.28 MiB/step`) & Differs in Physics:** Our minimal `Agents.jl` benchmark loop allocates per-step neighbor/tuple state (`78.28 MiB` at `50k`) and omits rotational heading relaxation, wall segment repulsion, and XPBD contact projection; `SimCrowd`'s Morton CSR index + preallocated typed buffers keep `CSM-V3` allocations under `0.1 MB` on CPU and `53.4 KB` on CUDA.
3. **GPU Residency (`GPUSimSession`):** Keeping agent arrays resident in VRAM across simulation frames bypasses per-step ECS gather/scatter altogether, reaching **`0.277 ms/step`** (`180.7×` real-time factor at `50,000` agents on RTX 3070).

For empirical accuracy parity across RiMEA `T1`, Weidmann FD, RiMEA `T6`, Seyfried bottlenecks, and IMO-8 counterflow (`SimCrowd` vs. `JuPedSim 1.4.2`), see [Crowd Verification — Section 5](../verification/crowd-verification.md#jupedsim-vv-comparison).

---

## 2. Neighbor Search Scaling: `RadixSpatialHash` vs. `PointNeighbors.jl`

Every microscopic crowd model needs a spatial neighbor index so each pedestrian checks only nearby neighbors within `cutoff = 2.0 m` instead of scanning all $O(N^2)$ pairs. Measured apples-to-apples with forced full spatial rebuild on every step (full Morton Z-curve encoding + `Int32` radix sort + Compressed Sparse Row index vs. `PointNeighbors.jl` `FullGridCellList + ParallelUpdate`) followed by a full neighbor-count traversal:

**How to read this table:** `Build (ms)` measures constructing the spatial lookup structure from agent coordinates; `Total (ms)` includes both rebuilding the index and traversing every agent's local neighborhood.

| Backend | Density ($\mathrm{ped/m^2}$) | Agents ($N$) | `RadixSpatialHash` Build (ms) | `RadixSpatialHash` Total (ms) | `PointNeighbors` Total (ms) | Speedup / Notes |
| :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| **CPU (8T)** | `0.5` | 1,000 | 0.069 | **0.218** | 0.202 | Parity (`~0.2 ms`) |
| **CPU (8T)** | `0.5` | 10,000 | 0.173 | **0.544** | 2.414 | **`4.4×` faster** |
| **CPU (8T)** | `0.5` | 50,000 | 1.037 | **2.826** | 12.662 | **`4.5×` faster** |
| **CPU (8T)** | `4.0` | 1,000 | 0.142 | **0.546** | 1.312 | **`2.4×` faster** |
| **CPU (8T)** | `4.0` | 10,000 | 0.414 | **2.275** | 9.494 | **`4.2×` faster** |
| **CPU (8T)** | `4.0` | 50,000 | 0.664 | **3.625** | 46.085 | **`12.7×` faster** |
| **RTX 3070 CUDA** | `0.5` | 50,000 | 0.161 | **0.228** | — | Device-native Morton CSR |
| **RTX 3070 CUDA** | `4.0` | 50,000 | 0.187 | **0.378** | — | Device-native Morton CSR |

---

## 3. Full `SimCrowd` Step Sweep — Open (`ρ = 0.5`) & Dense Crush (`ρ = 4.0`)

**How to read Tables 3.1 & 3.2:** Each row benchmarks one microscopic pedestrian law from [Crowd Verification](../verification/crowd-verification.md#crowd-primer) at agent count $N$, comparing `8T` CPU step time against `GPUSimSession` on RTX 3070 CUDA. `Optional Render Sync (ms)` measures the optional GPU-to-CPU copy only needed when streaming frames to the Godot 3D viewport (skipped in headless sweeps or synced once per display frame).

### 3.1 Open Concourse ($\rho = 0.5\,\mathrm{ped/m^2}$)

| Micro Model | Agents ($N$) | 8T CPU (ms) | RTX 3070 CUDA (ms) | Speedup vs. 8T CPU | GPU RTF ($\Delta t = 0.05\,\mathrm{s}$) | GPU Step Alloc | Optional Render Sync (ms) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **CSM-V3** | 1,000 | 0.510 | **0.138** | **3.7×** | **362.1×** | **44.5 KB** | 0.129 |
| **CSM-V3** | 10,000 | 1.222 | **0.179** | **6.8×** | **279.2×** | **50.4 KB** | 1.037 |
| **CSM-V3** | 50,000 | 4.907 | **0.277** | **17.7×** | **180.7×** | **53.4 KB** | 5.210 |
| **Karamouzas TTC** | 10,000 | 2.298 | **0.172** | **13.4×** | **290.7×** | **166.3 KB** | 0.590 |
| **Karamouzas TTC** | 50,000 | 10.007 | **0.306** | **32.7×** | **163.4×** | **169.3 KB** | 2.972 |
| **Circular GCF** | 10,000 | 1.886 | **0.190** | **9.9×** | **262.6×** | **62.4 KB** | 0.617 |
| **Circular GCF** | 50,000 | 8.055 | **0.325** | **24.8×** | **153.7×** | **65.3 KB** | 3.032 |
| **SFM-Viscous** | 10,000 | 1.754 | **0.168** | **10.4×** | **298.4×** | **62.4 KB** | 0.604 |
| **SFM-Viscous** | 50,000 | 8.123 | **0.317** | **25.6×** | **157.9×** | **65.3 KB** | 3.030 |
| **ORCA + XPBD** | 50,000 | 10.678 | **1.085** | **9.8×** | **46.1×** | **43.0 KB** | 2.857 |

### 3.2 Dense Bottleneck Crush ($\rho = 4.0\,\mathrm{ped/m^2}$)

| Micro Model | Agents ($N$) | 8T CPU (ms) | RTX 3070 CUDA (ms) | Speedup vs. 8T CPU | GPU RTF ($\Delta t = 0.05\,\mathrm{s}$) | GPU Step Alloc |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| **CSM-V3** | 1,000 | 1.426 | **0.250** | **5.7×** | **199.9×** | **44.5 KB** |
| **CSM-V3** | 10,000 | 2.764 | **0.290** | **9.5×** | **172.4×** | **50.4 KB** |
| **CSM-V3** | 50,000 | 10.766 | **0.530** | **20.3×** | **94.4×** | **53.4 KB** |
| **Karamouzas TTC** | 50,000 | 49.687 | **0.781** | **63.6×** | **64.0×** | **169.3 KB** |
| **Circular GCF** | 50,000 | 35.045 | **0.634** | **55.3×** | **78.9×** | **65.3 KB** |
| **SFM-Viscous** | 50,000 | 32.005 | **0.626** | **51.1×** | **79.9×** | **65.3 KB** |
| **ORCA + XPBD** | 50,000 | 25.705 | **18.128** | **1.42×** | **2.76×** | **43.0 KB** |

---

## 4. Mesoscopic Navigation & Real-Time GPU Voronoi Analytics

**How to read this table:** These rows isolate HERMES's *mesoscopic* pathfinding and real-time analytics kernels — Eikonal `FMM` geodesic routing across square grids (`100×100` to `512×512` cells), `IRM` corridor table queries for `50,000` agents, full `MultiLayerLCT + GPU-IRM` end-to-end stepping, and Jump-Flooding Voronoi (`JFA`) + Fruin Level-of-Service heatmaps:

| Pipeline / Kernel | Resolution / Agents ($N$) | 8T CPU (ms) | RTX 3070 CUDA (ms) | Speedup vs. 8T CPU | Effective Rate / RTF |
| :--- | :--- | ---: | ---: | ---: | :--- |
| **Tile-Swept GPU Eikonal `FMM`** | `100 × 100` (10k cells) | 1.460 | **0.617** | **2.37×** | `~1,620 Hz` |
| **Tile-Swept GPU Eikonal `FMM`** | `256 × 256` (65k cells) | 7.292 | **2.071** | **3.52×** | `~483 Hz` |
| **Tile-Swept GPU Eikonal `FMM`** | `512 × 512` (262k cells) | 27.842 | **9.143** | **3.05×** | `~109 Hz` |
| **Pure `IRM` (`FlatCorridorTable`)** | 50,000 agents | 0.252 | **0.0145** | **17.4×** | `~68,965 Hz` (`3,448×` RTF) |
| **`MultiLayerLCT + GPU-IRM + TTC`** | 50,000 agents | — | **0.265** | — | `~3,774 Hz` (`188.7×` RTF) |
| **`MultiLayerLCT + GPU-IRM + CSM-V3`** | 50,000 agents | — | **0.286** | — | `~3,497 Hz` (`174.8×` RTF) |
| **GPU JFA Voronoi + Fruin LOS (`256×256`)** | 50,000 agents | — | **0.137** | — | `~7,300 Hz` |

---

## 5. Architectural & V&V Ecosystem Comparison

**How to read this table:** Each row compares an open or commercial crowd framework across **Core Stack & License**, **GPU Residency** (`50,000`-agent step throughput), **Built-In Crowd V&V Standards** (automated regulatory/empirical test suites), **DES / Material-Handling Coupling**, and primary architectural strengths.

| Framework | Core Stack & License | GPU Residency (`50k` Steps) | Built-In Crowd V&V Standards | DES / Material-Handling Coupling | Where It Excels |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **HERMES `SimCrowd`** | Julia + CUDA + Godot 4 (Community / Commercial) | **Yes (`4.45 ms` 8T CPU · `0.277 ms` CUDA)** + GPU FMM + GPU Voronoi | **Yes (`58/58 MUST`, RiMEA `T1–T15`, IMO 1533, ISO 20414)** | **Native** (`SimDES.jl` queues, ZPA conveyors, turnstiles) | Multi-paradigm crowd + industrial DES, real-time GPU scale, studio GUI |
| **`JuPedSim 1.4.2`** | C++ + Python API (`LGPLv3`) | No (CPU-only; `43.98–46.61 ms/step`) | **Yes** (Forschungszentrum Jülich canonical RiMEA/FD models) | Minimal (no built-in ZPA conveyor / DES kernel) | Peer-reviewed open research baselines, DXF/walkable-area workflows |
| **`Agents.jl v7.1.3`** | Julia (`MIT`) | CPU-first (`39.15 ms/step`; custom CUDA required) | No built-in evacuation V&V suite | No built-in industrial DES kernel | General-purpose scientific ABMs (graphs, grids, ecology, economics) |
| **`Vadere`** | Java JVM (`LGPLv3`) | No (JVM CPU-bound) | Academic egress benchmarks (RiMEA) | No | Cognitive/behavioral pedestrian research and OSM workflows |
| **`FLAME GPU 2`** | C++ / CUDA (`MIT`) | **Yes** (massively parallel GPU ABM) | User-implemented | User-implemented | Custom ultra-scale GPU ABM SDKs written in C++/CUDA |
| **Commercial Tools** *(e.g. Pathfinder, MassMotion)* | Closed Commercial Desktop | Proprietary multi-core / OpenGL viz | Published RiMEA / IMO 1533 / NIST TN 1822 V&V reports | Separate product ecosystems *(or AnyLogic single-toolset)* | Mature BIM/CAD importers & established regulatory familiarity |

*(Runtime comparisons against closed commercial tools are intentionally omitted because EULAs and closed binaries prevent open external reproduction; comparison above reflects documented architectural capabilities and published V&V standards.)*
