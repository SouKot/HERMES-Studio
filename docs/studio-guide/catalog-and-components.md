# Component Catalog & Building Blocks

Every element placed in HERMES Studio originates from the **Catalog** tab in the left dock (filterable by name via **Filter components...**). Public Community and Commercial builds expose **10 domain categories** spanning discrete-event logistics, continuous pedestrian crowds, hybrid coupling, instrumentation, and *Experimental Preview* fire/CFD blocks.

You can place any component using either workflow:

- **Drag and drop** directly from the **Catalog** onto either the **2D Canvas** (including directly inside a **Walkable Concourse / Room** or **Fluid Domain**) or the **3D Viewport** to place the element at the exact cursor coordinate (snapped to `0.25 m`) and select it immediately in the Inspector.
- **Click** any Catalog item to spawn it near the center of your current 2D canvas view (auto-selected in the Inspector; repeated clicks cascade slightly so blocks never stack invisibly on top of each other).

## 1. Material Handling & Storage

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Belt / Roller Conveyor** | `conveyor` | Supports `free_flow` (continuous travel), `accumulating` (zero-pressure accumulation / ZPA photo-eye zones), and `indexing` (periodic step pulses). Enforces strict outlet-blocked and upstream-jam clamping with zero item loss or silent overrun. |
| **Storage Rack** | `storage_rack` | 3D multi-bay, multi-level, single-deep or double-deep rack (`bays`, `levels`, `depth`) supporting `fifo`, `lifo`, `by_sku_zone` (ABC slotting), and `nearest_empty` putaway/retrieval policies plus `min_dwell_sec`. |
| **Path Network** | `path_network` | Directed 1-way (`1W`) and 2-way (`2W`) floor guidepath graph (`Dijkstra` / `A*` shortest path, Connectivity Matrix, entity access-face docking, live node blocking/unblocking, and control areas). |
| **Transporter / AGV Fleet** | `transporter` | Fixed-path material handling vehicles in two modes: **`:automatic`** (autonomous AGVs/AMRs with optional battery/charging) and **`:manual`** (forklifts/tuggers seizing licensed drivers from a linked `resource_pool`). |

## 2. Storage & Queues

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Queue / Staging Buffer** | `queue` | Finite or infinite buffer capacity with 6 dispatch disciplines: `FIFO`, `LIFO`, `Priority`, `EDD` (Earliest Due Date), `SPT` (Shortest Processing Time), and `Custom` comparator hook (`entity_a, entity_b`). |

## 3. Processing & Flow Control

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Server / Assembly Station** | `server` | Multi-server parallel processing ($c \ge 1$) with 7-state tracking (`Working`, `Setup`, `Wait Resource`, `Starved`, `Blocked`, `Failed`, `Off-Shift`). Supports generalized failure profiles (`operating_time`, `calendar_time`, `cycle_count`), `preempt_resume`, sequence-dependent changeover matrices, and `resource_pool` operator assignments. |
| **Combiner (Pack / Join / Batch)** | `combiner` | Multi-port assembly/palletizing station joining a carrier (e.g. empty pallet) with BOM quantities of components (`pack`, `join`, `batch`) and attribute merge rules (`sum`, `max`, `concat`). |
| **Separator (Unpack / Dismantle)** | `separator` | Splits packed carriers or batches back into original child entities (`unpack`) or copies (`split`), preserving child SKUs and attributes cleanly. |
| **Diverter (Branch & Sorter)** | `diverter` | High-speed multi-branch sorter supporting `probabilistic` weights, `round_robin`, `shortest_queue`, `sequence_pattern`, `by_priority`, and visual `attribute_rules` (`==`, `!=`, `<`, `<=`, `>`, `>=`) with optional `overflow_port`. |

## 4. Resources & Shared Labor

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Resource Pool (Operators / Tools)** | `resource_pool` | Shared pool of human operators, maintenance technicians, licensed forklift drivers, or tooling fixtures. Supports skills tags, shift calendars, preemption policies, and optional walking along a `path_network`. |

## 5. I/O Boundary

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Source / Infeed** | `source` | Entity generator supporting deterministic, exponential, Erlang, normal, triangular, and time-varying NHPP arrival patterns, batch arrivals, initial attributes, and max-entity caps. |
| **Sink / Discharge** | `sink` | Terminal entity collector recording throughput, sojourn cycle time, and custom `on_entry` metrics/invariants. |

## 6. Crowd & Pedestrian

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Crowd Spawner** | `crowd_spawner` | Continuous pedestrian agent generator supporting `constant`, `poisson`, and `burst` (flight-wave) arrivals plus weighted `pedestrian_profiles` (walking speed, body radius, archetype, luggage). |
| **Exit Goal / Doorway** | `exit_goal` | Destination waypoint / egress target tracking arrival counts, clearance times, and doorway hydrographs. |
| **Walkable Concourse / Room** | `walkable_room` | Polygonal or rectangular navigable floor domain (edit polygon vertices in 2D via **Edit Polygon**) assigned to a floor elevation. |
| **Vertical Connector** | `vertical_connector` | Multi-floor circulation (`Stairs`, `Elevator`, `Escalator`) linking crowd movement seamlessly across vertical `Elev Z` levels. |
| **Obstacle Barrier / Pillar** | `obstacle_wall` | Solid wall or structural pillar constraining pedestrian navigation; supports a `passable` flag for retractable stanchions or openable partitions. |

## 7. Hybrid & Multi-Paradigm Coupling

See the [Three-Domain Coupling Matrix](../verification/index.md#coupling-matrix) for the exact runtime data/event channels connecting `SimDES`, `SimCrowd`, and `SimFluid`.

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Hybrid Turnstile / Portal** | `hybrid_portal` | Bidirectional DES–Crowd handoff converting walking pedestrians into discrete queue/server entities and releasing processed agents back into 3D crowd navigation. |
| **Hybrid Doorway / Gate** | `hybrid_gate` | Latchable/unlatchable doorway controlled by timers or `ControlNetwork` / `controller_plc` signals (used in RiMEA bottleneck & smoke-interlock models). |
| **Transfer / Pickup Station** | `transfer_station` | Physical synchronization station (such as airport baggage claim carousels or staging docks) pairing discrete items with pedestrian agents. |

## 8. Templates & Subgraphs

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Queue-Server Workcell** | `queue_server_station` | Pre-packaged composite queue + server workcell template ready to drop onto a canvas. Any custom group saved via **Template** also appears in this category. |

## 9. Instrumentation & Scopes

| Component | `kind` | Purpose |
| :--- | :--- | :--- |
| **Chart Station** | `chart_station` | In-scene chart collector driving dedicated tabs inside **SimPlot** (`Charts` window). |
| **2D Oscilloscope Scope** | `scope_2d` | Real-time continuous waveform / queue trace plotted against simulation time. |
| **Digital Gauge** | `digital_meter` | Large numeric KPI readout updated by simulation metrics or `set_gauge!`. |
| **Distribution Histogram** | `histogram_sink` | Live frequency histogram for waiting times, service times, or sojourn distributions. |
| **3D Phase Scope** | `state_space_3d` | Three-variable trajectory phase plot (`ImPlot3D`) inside SimPlot. |
| **X-Y Scatter Scope** | `xy_scatter` | Real-time bivariate scatter plot (for example, density vs. speed fundamental diagrams). |

## 10. Data & Schedules

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Data Table & Schedule (FIDS)** | `data_table` | Structured multi-column tabular schedule or lookup table with inline cell editing, CSV/JSON import, and **Verification Dossier** milestone role (`table_role == "verification_dossier"`). |
| **Shift Schedule** | `shift_schedule` | Recurring shift and break calendar (`work` and `break` windows, `preempt_resume` vs. `finish_current`) attachable to sources, servers, resource pools, and transporters. |

## 11. Fire & Fluid Dynamics *(Experimental Preview)*

!!! warning "Experimental Preview: Not Certified for Regulatory Fire Engineering Sign-Off"
    The components below run on CPU/preview kernels in Community Beta `v0.2.0-beta` for interactive learning and coupled smoke-egress experimentation. Full NIST FDS 6.11.1 open V&V parity is scheduled for a future `v0.5+` release. See the [Verification & Accuracy Hub](../verification/index.md), the [Three-Domain Coupling Matrix](../verification/index.md#coupling-matrix), and [Weak 2-Way Crowd–Fluid Coupling & Pitfalls](../verification/experimental-fire-scope.md#weak-two-way-coupling).

| Component | `kind` | Purpose |
| :--- | :--- | :--- |
| **Fluid Domain / CFD Mesh** | `fluid_domain` | 3D structured low-Mach Navier–Stokes grid resolution, bounds, ambient temperature, and slice/volume rendering settings. |
| **Fire Burner / Heat Source** | `fire_burner` | Volumetric/surface heat release rate (HRR kW), ramp curve, and soot yield source. |
| **Boundary Vent / Louver** | `fluid_vent` | Open doorway, supply louver, or controllable exhaust fan (modulate flow dynamically via `controller_plc` or `HermesAPI`). |
| **Virtual Detector / Sensor** | `virtual_detector` | Point thermocouple, optical smoke obscuration detector (with Cleary lag), or heat flux sensor. |
| **Controller PLC / Interlock** | `controller_plc` | Declarative threshold/interlock controller linking sensors or `HermesAPI` signals to gates, vents, or beacons. |

Next: configure element behavior across all 6 Inspector tabs in [Inspector & Properties](inspector-and-properties.md).
