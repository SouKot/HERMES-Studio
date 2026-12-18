# Scene Properties & Unified 6-Tab Inspector

Clicking **empty canvas** displays **Scene Properties** in the right dock; clicking **any component** (or **multi-selecting** elements) switches the right dock to the unified **Element Inspector**.

## 1. Scene Properties (Model-Level Settings)

| Group | Fields & Purpose |
| :--- | :--- |
| **Scene Metadata** | `Scene Name`, `Author`, `Description`, and current file `Location`. |
| **Simulation Parameters** | **`Mode`** (`des`, `abm`, `cfd`, `hybrid`), **`Duration`**, **`Warmup`** (period excluded from steady-state KPI stats), **`Random Seed`** (ensures bit-for-bit reproducible replications), and **`Time Unit`**. |
| **Execution Backend** | Choose serial `SimDES` execution or multi-threaded conservative PDES (`SimDES PDES`), plus crowd algorithm selection (`csm_v3`, `ttc`, `gcf`, `sfm_viscous`, `fmm`, `mlecm`). |
| **Default Product Entity** | Configure default dimensions, mass/color metadata, and attributes attached to entities generated when no custom source override is set. |
| **Spatial Levels & Bounds** | Add/edit floor levels (`Elev Z`, `Height`, `Vis`), **`Shift elements when level elevation changes`**, and scene outer `X/Y/Z` spatial bounds. |

## 2. Element Inspector — All 6 Tabs

Every element shares a consistent **Pinned Header** (color swatch, editable name/rename trigger `++f2++`, `kind` badge, **Undock** button), **6 Underlined Tabs**, scrollable body, and **Pinned Footer** (`Duplicate`, `Delete`).

![Unified 6-Tab Element Inspector](../assets/studio-guide/04_inspector_six_tabs.png)

*Selecting any element on the canvas opens its header, 6-tab bar (`Process`, `Geometry`, `Ports`, `Rules`, `Hooks`, `Live`), and parameter editor.*

=== "1. Process"

    Configures physical capacity, stochastic distributions, kinematics, failures, and domain parameters:

    - **Stochastic Distributions:** Select `constant` / `deterministic`, `exponential`, `erlang` ($k, \mu$), `normal`, `triangular`, or time-varying `NHPP` schedules with live embedded **Distribution Sparkline** preview.
    - **MTBF / MTTR Failures:** Enable `MTBF_MTTR` on stations/conveyors to model stochastic breakdowns (`Mean Time Between Failures` and `Mean Time To Repair`).
    - **Conveyors & Crowds:** Set conveyor length/speed/ZPA zones (`free_flow`, `accumulating`, `indexing`), or edit `pedestrian_profiles` weights, desired speed $v_0$, and relaxation time on `crowd_spawner` nodes.
    - **Safety Color Coding:** Fields editable live while running are badged in green; structural parameters requiring a reset before taking effect are badged in amber.

=== "2. Geometry"

    Controls exact 2D and 3D spatial placement:

    - **Transform:** `X`, `Y`, `Z` coordinates, heading rotation (degrees), and `Length` / `Width` / `Height` bounds.
    - **Floor Assignment:** Assign the element to a configured Spatial Level so toggling floor `Vis` or shifting `Elev Z` updates 2D & 3D views cleanly.
    - **Waypoints & Polygons:** Edit conveyor centerline spline control points or `walkable_room` polygon vertices numerically (or drag visually in 2D/3D).
    - **Visual Preset:** Select built-in 3D representation presets (such as `fids_billboard`, `controller_plc`, conveyor frames, or automated machine housings).

=== "3. Ports"

    Manages typed dynamic ports on standard elements and flattened Subgraphs:

    - **Port Directions & Types:** Add/inspect `input`, `output`, and `signal` ports with explicit data types and priority ordering (`slot_order` 1..N).
    - **Port Diagnostics:** Quickly spot unconnected required ports or type mismatches before running.

=== "4. Rules"

    Opens the visual **Attribute Rule Builder** (`authoring_rule_builder.gd`) for zero-code entity conditioning:

    - Stamp custom attributes (e.g., `:priority`, `:route_tag`, `:sku_class`) onto entities at arrival or departure without writing Julia hooks.
    - Define declarative weighted or conditional routing expressions directly on outgoing connections.

=== "5. Hooks"

    Attaches custom Julia `HermesAPI` behavior to element lifecycle events (`on_entry`, `on_service_start`, `on_service_complete`, `on_exit`, `on_pull`, `on_event`, or model `on_step`):

    - **Bind to Shared Module Function (Recommended):** Select any reusable function defined in **Script Studio -> Shared Modules** from the dropdown so multiple stations share one maintained implementation.
    - **Edit in Script Studio:** Click the inline button to jump straight to that exact hook or module function inside the Script Studio editor.

=== "6. Live (Telemetry)"

    Turns into **`● Live`** with real-time execution metrics while a simulation is running:

    - **Status & Utilization Bar:** Displays current state (`Idle`, `Busy`, `Blocked`, `Failed`) and live utilization percentage (`0–100%`).
    - **KPI Readouts:** Queue occupancy, total processed count, mean waiting time, and instantaneous throughput.
    - **Runtime Overrides:** Adjust `runtime_editable` parameters (such as conveyor speed or target service rate) live mid-run and observe downstream response immediately.

## Safe Element Renaming (`++f2++`)

Press **`++f2++`** while an element is selected to focus its ID/name field. Renaming an element through the Inspector updates all references safely across connections, flow graphs, `ControlNetwork` interlocks, and Outliner entries in one atomic operation.

Next: wire nodes, dynamic ports, subgraphs, and PLC interlocks in [Flow Graphs, Subgraphs & Control Networks](flow-graphs-and-subgraphs.md).
