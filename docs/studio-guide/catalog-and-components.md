# Component Catalog & Building Blocks

Every element placed in HERMES Studio originates from the **Catalog** tab in the left dock (filterable by name via **Filter components...**). Public Community and Commercial builds expose **10 domain categories** spanning discrete-event logistics, continuous pedestrian crowds, hybrid coupling, instrumentation, and *Experimental Preview* fire/CFD blocks.

You can place any component using either workflow:

- **Drag and drop** directly from the **Catalog** onto either the **2D Canvas** (including directly inside a **Walkable Concourse / Room** or **Fluid Domain**) or the **3D Viewport** to place the element at the exact cursor coordinate (snapped to `0.25 m`) and select it immediately in the Inspector.
- **Click** any Catalog item to spawn it near the center of your current 2D canvas view (auto-selected in the Inspector; repeated clicks cascade slightly so blocks never stack invisibly on top of each other).

## 1. Material Handling & Storage

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Belt / Roller Conveyor** | `conveyor` | Supports `free_flow` (continuous travel), `accumulating` (zero-pressure accumulation / ZPA photo-eye zones), and `indexing` (periodic step pulses). Renders a live speed-synced scrolling belt texture that pauses and tints when blocked or held, plus GPU-instanced ZPA photo-eye zone lights (`Auto` / `Always On` / `Off`), enforcing strict outlet-blocked and upstream-jam clamping with zero item loss or silent overrun. |
| **Storage Rack** | `storage_rack` | 3D multi-bay, multi-level, single-deep or double-deep rack (`bays`, `levels`, `depth`) with selectable industrial 3D presets (`selective_rack`, `double_deep_rack`, `cantilever_rack`) supporting `fifo`, `lifo`, `by_sku_zone` (ABC slotting), and `nearest_empty` putaway/retrieval policies plus `min_dwell_sec`. |
| **Path Network** | `path_network` | Directed 1-way (`1W`) and 2-way (`2W`) floor guidepath graph (`Dijkstra` / `A*` shortest path, Connectivity Matrix, entity access-face docking, live node blocking/unblocking, and live GPU-instanced control-area occupancy glow). |
| **Transporter / AGV Fleet** | `transporter` | Fixed-path material handling vehicles in two modes: **`:automatic`** (autonomous AGVs/AMRs with optional battery/charging) and **`:manual`** (forklifts/tuggers seizing licensed drivers from a linked `resource_pool`). |

## 2. Storage & Queues

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Queue / Staging Buffer** | `queue` | Finite or infinite buffer capacity with 6 dispatch disciplines (`FIFO`, `LIFO`, `Priority`, `EDD`, `SPT`, and `Custom` comparator hook), configurable 2D/3D visual layouts (`Line`, `Multi-Lane Grid`, `Stack`), `Max Visual Layers`, item spacing, `+N` overflow badges, and a live proportional color-coded fill gauge bar in 3D. |

## 3. Processing & Flow Control

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Server / Assembly Station** | `server` | Multi-server parallel processing ($c \ge 1$) with live 7-state Andon beacon towers and status rims (`Working`, `Setup`, `Wait Resource`, `Starved`, `Blocked`, `Failed`, `Off-Shift`). Supports generalized failure profiles (`operating_time`, `calendar_time`, `cycle_count`), `preempt_resume`, sequence-dependent changeover matrices, per-part-type processing overrides (`service_time_by_type`), machine `speed_factor` scaling, `first_available` / `by_sequence` routing, `resource_pool` operator assignments, and optional `output_entity_type` part transformation on completion. |
| **Combiner (Pack / Join / Batch)** | `combiner` | Multi-port assembly/palletizing station joining a carrier (e.g. empty pallet) with BOM quantities of components (`pack`, `join`, `batch`), automatic 3D carrier volume/weight packing (`auto_from_volume`), `output_entity_type` assignment, and attribute merge rules (`sum`, `max`, `concat`). |
| **Separator (Unpack / Dismantle)** | `separator` | Splits packed carriers or batches back into original child entities (`unpack`) or copies (`split`), preserving child SKUs and attributes cleanly. |
| **Diverter (Branch & Sorter)** | `diverter` | High-speed multi-branch sorter (`popup_wheel_sorter`, animated `swing_arm_diverter` with active output-port LEDs, or `logical_node`) supporting `probabilistic` weights, `round_robin`, `shortest_queue`, `lowest_utilization`, `most_free_capacity`, `first_available`, `by_sequence`, `sequence_pattern`, `by_priority`, and visual `attribute_rules` (`==`, `!=`, `<`, `<=`, `>`, `>=`, `in`, `contains`) with `block_upstream`, `reroute_open`, or `overflow_port` handling and optional `switch_time_sec`. |

### Queue vs. Diverter (and When *Not* to Use a Queue `on_exit` Hook) {#queue-vs-diverter}

Because both a **Queue** and a **Diverter** sit between processing stations and forward items downstream, it is easy to wonder why both exist — or whether you can replace a Diverter with a Queue plus an `on_exit` Script Studio hook.

The mental model is simple:

- A **Queue** decides **how many items can wait and in what order they leave** (`capacity` + `FIFO`, `LIFO`, `Priority`, `EDD`, `SPT`, or custom comparator).
- A **Diverter** decides **which downstream branch an item enters** (`out_1`, `out_2`, …) and **what happens if that branch is full** (`block_upstream`, `reroute_open`, or `overflow_port`) — **without acting as a storage buffer**.

#### Side-by-Side Comparison

| Capability | **Queue (`queue`)** | **Diverter (`diverter`)** | **Queue + `on_exit` Hook** |
| :--- | :--- | :--- | :--- |
| **Primary role** | Buffering & release ordering | Multi-branch routing & sorting | Custom scripted escape hatch |
| **Holds waiting WIP (`capacity`)?** | **Yes** (finite or infinite buffer) | **No** (push-fed routing hub — never adds a fake buffer) | **Yes** (inherits Queue buffer) |
| **Physical actuation delay** | `0 s` (storage only) | Optional **`switch_time_sec`** (e.g., pusher / sorter gate time) | `0 s` |
| **Output ports & canvas clarity** | Single `flow_out` port | Named **`out_1`, `out_2`, …** ports + optional `overflow_port` | Single `flow_out` port (logic hidden in code) |
| **Blocked-branch handling** | Waits inside queue | Built-in **`block_upstream`** (non-re-rolling), **`reroute_open`**, **`overflow_port`** | Must hand-code; naive random hooks **re-roll on every retry** |
| **Parallel DES (PDES) support** | **Yes** (full compiled fast path) | **Yes** (full compiled fast path) | **No** (arbitrary hook closures disable PDES for thread safety) |
| **Zero-code GUI & Safe-Mode MCP** | **Yes** | **Yes** (8 built-in strategies) | Requires Script Studio (gated in MCP Safe Mode) |
| **Built-in telemetry** | `queue_length`, wait time $W_q$ | `total_routed`, `counts_by_port`, `overflow_count`, `blocked_pct` | Must maintain manual counters |

#### Five Examples That Highlight Each Difference

=== "1. Probabilistic QA Split (No Re-Roll Bias & No Fake Buffer)"

    **Scenario:** After inspection, `80%` of parts pass to **Packaging** (`out_1`) and `20%` go to a finite-capacity **Rework Bench** (`out_2`).

    ```mermaid
    flowchart LR
        QC["QC Server"] --> DIV["Diverter (80/20, block_upstream)"]
        DIV -->|"out_1 (80%)"| PKG["Packaging"]
        DIV -->|"out_2 (20%)"| RWK["Rework (cap 2)"]
    ```

    - **Why use a Diverter:** It connects directly after `QC Server` without inserting an artificial buffer. More importantly, with `blocked_behavior = "block_upstream"`, the Diverter **commits** each part's random outcome once. If Rework is temporarily full, a failed part waits for Rework to open instead of being re-drawn.
    - **Pitfall with `Queue + on_exit`:** When a downstream station is full, `on_exit` fires again on every blocked retry. A naive hook such as `rand_uniform() < 0.8 ? route_to!(:pkg) : route_to!(:rework)` silently **re-rolls the dice** on every retry and leaks defective parts into Packaging whenever Rework backs up!

=== "2. High-Speed Conveyor Sorter (Actuation Delay + Overflow Loop)"

    **Scenario:** Cartons leaving a belt conveyor pass a mechanical pusher (`switch_time_sec = 0.6 s`) that routes `sku == "EXPRESS"` to `out_1` and `sku == "STANDARD"` to `out_2`. If the target lane is jammed, the carton must keep riding into a recirculation loop (`out_3`).

    ```mermaid
    flowchart LR
        CONV["Main Belt"] --> DIV["Diverter (attribute_rules, 0.6 s, overflow_port)"]
        DIV -->|"out_1: EXPRESS"| L1["Express Lane"]
        DIV -->|"out_2: STANDARD"| L2["Standard Lane"]
        DIV -.->|"out_3: overflow"| REC["Recirculation Loop"]
    ```

    - **Why use a Diverter:** Models physical pusher actuation time (`switch_time_sec`), evaluates `attribute_rules` visually with zero code, automatically diverts jammed cartons via `blocked_behavior = "overflow_port"`, and reports `counts_by_port` + `overflow_count` directly in SimPlot. A `Queue` has neither `switch_time_sec` nor an overflow port.

=== "3. Parallel Machines: Queue Alone vs. Queue + Diverter"

    **Scenario A — Two identical CNC machines:**

    ```mermaid
    flowchart LR
        SRC["Source"] --> Q["Input Queue (FIFO, cap 40)"] --> SRV["CNC Cell (Server, servers = 2)"] --> SNK["Sink"]
    ```

    You do **not** need a Diverter here — a single `Queue` feeding a `Server` with `servers = 2` is cleaner and mathematically exact.

    **Scenario B — Heterogeneous lines (e.g., Fast CNC + Legacy CNC, or separate downstream queues):**

    ```mermaid
    flowchart LR
        SRC["Source"] --> Q["Order Queue (EDD / Priority)"] --> DIV["Diverter (lowest_utilization, reroute_open)"]
        DIV -->|"out_1"| FAST["CNC Fast (3 s)"]
        DIV -->|"out_2"| OLD["CNC Legacy (6 s)"]
    ```

    Here both blocks play distinct roles: **`Queue`** buffers orders and sequences them by due date (`EDD`), while **`Diverter`** balances load across distinct machines with `reroute_open` and tracks separate `diverter.blocked_pct` vs. `queue.queue_length` metrics.

=== "4. Large Multi-Line Facilities Running Parallel DES (PDES)"

    **Scenario:** A 50-station factory or terminal where you want HERMES's execution planner to engage **Parallel DES (PDES)** across CPU threads.

    - **Why use a Diverter:** Every built-in `Queue` and `Diverter` strategy runs on compiled, engine-owned state machines (`has_des_hooks = false`), keeping **PDES** unlocked.
    - **Pitfall with `Queue + on_exit`:** Even though Julia JIT-compiles your hook, arbitrary user closures can read or mutate shared globals and cross-partition state. For thread safety and determinism, the execution planner automatically disables PDES whenever any zone hook is attached and falls back to serial execution (plus per-event `HookContext` overhead).

=== "5. When to Choose Queue Alone — or a Hook"

    - **Use `Queue` alone** whenever you only need storage capacity and dispatch ordering (`FIFO`, `LIFO`, `Priority`, `EDD`, `SPT`) feeding one downstream block (or one multi-channel `Server`).
    - **Use a Script Studio hook** only when the branching rule truly cannot be expressed declaratively — for example, scoring downstream lanes by a combined formula of item urgency, live operator skill availability, and a custom `Data Table` lookup.
    - **Tip:** Even when you do need custom routing code, attaching your logic to a **Diverter's `on_route` hook** (`routing_strategy = "custom_hook"`) still preserves named branch ports (`out_1`, `out_2`, …), `switch_time_sec`, and automatic `counts_by_port` telemetry.

## 4. Resources & Shared Labor

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Resource Pool (Operators / Tools)** | `resource_pool` | Shared pool of human operators, maintenance technicians, licensed forklift drivers, or tooling fixtures. Supports skills tags, shift calendars, preemption policies, and optional walking along a `path_network`. |

## 5. I/O Boundary

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Source / Infeed** | `source` | Entity generator supporting deterministic, exponential, Erlang, Weibull, LogNormal, Gamma, normal, triangular, and time-varying NHPP arrival patterns, batch arrivals (`entities_per_arrival`), weighted multi-part arrival mixes (`entity_type_mix`), `entity_type` blueprint binding, initial attributes, and max-entity caps. |
| **Sink / Discharge** | `sink` | Terminal entity collector recording throughput, sojourn cycle time, and custom `on_entry` metrics/invariants. |

## 6. Crowd & Pedestrian

| Component | `kind` | Key Modes & Notes |
| :--- | :--- | :--- |
| **Crowd Spawner** | `crowd_spawner` | Continuous pedestrian agent generator supporting `constant`, `poisson`, and `burst` (flight-wave) arrivals plus weighted `pedestrian_profiles` (walking speed, body radius, archetype, luggage). |
| **Exit Goal / Doorway** | `exit_goal` | Destination waypoint / egress target tracking arrival counts, clearance times, and live doorway hydrographs (`ped/s` and specific flow $J_s = J / b$). |
| **Walkable Concourse / Room** | `walkable_room` | Polygonal or rectangular navigable floor domain (edit polygon vertices in 2D via **Edit Polygon** or import directly from 2D `.dxf` floorplans) with live occupancy and Fruin Level of Service (LOS A–F) telemetry. |
| **Waiting Zone / Lounge** | `waiting_zone` | First-class pedestrian seating, lounge, or holding area supporting 4 placement modes (`seating_slots`, `free_spread`, `roam_wander`, `standby_perimeter`), 4 composable release triggers (`dwell_time`, `batch_size`, `signal_or_gate`, `scheduled_interval`), capacity/overflow policies, and real-time Fruin LOS A–F telemetry. |
| **Snake Queue (Serpentine)** | `snake_queue` | Parametric serpentine / Tensabarrier queue automatically generating physical stanchion divider walls, GPU-instanced 3D posts & belt ribbons, strict FIFO arc-length spacing, 1-to-M pooled head dispatch across multiple downstream counters/kiosks, and optional balking/reneging. |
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
    The components below run on CPU/preview kernels in Community Beta `v0.3.0-beta` for interactive learning and coupled smoke-egress experimentation. Full NIST FDS 6.11.1 open V&V parity is scheduled for a future `v0.5+` release. See the [Verification & Accuracy Hub](../verification/index.md), the [Three-Domain Coupling Matrix](../verification/index.md#coupling-matrix), and [Weak 2-Way Crowd–Fluid Coupling & Pitfalls](../verification/experimental-fire-scope.md#weak-two-way-coupling).

| Component | `kind` | Purpose |
| :--- | :--- | :--- |
| **Fluid Domain / CFD Mesh** | `fluid_domain` | 3D structured low-Mach Navier–Stokes grid resolution, bounds, ambient temperature, and slice/volume rendering settings. |
| **Fire Burner / Heat Source** | `fire_burner` | Volumetric/surface heat release rate (HRR kW), ramp curve, and soot yield source. |
| **Boundary Vent / Louver** | `fluid_vent` | Open doorway, supply louver, or controllable exhaust fan (modulate flow dynamically via `controller_plc` or `HermesAPI`). |
| **Virtual Detector / Sensor** | `virtual_detector` | Point thermocouple, optical smoke obscuration detector (with Cleary lag), or heat flux sensor. |
| **Controller PLC / Interlock** | `controller_plc` | Declarative threshold/interlock controller linking sensors or `HermesAPI` signals to gates, vents, or beacons. |

Next: configure element behavior across all 6 Inspector tabs in [Inspector & Properties](inspector-and-properties.md).
