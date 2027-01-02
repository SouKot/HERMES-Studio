# Scene Properties & Unified 6-Tab Inspector

Clicking **empty canvas** displays **Scene Properties** in the right dock; clicking **any component** (or **multi-selecting** elements) switches the right dock to the unified **Element Inspector**.

## 1. Scene Properties (Model-Level Settings)

| Group | Fields & Purpose |
| :--- | :--- |
| **Scene Metadata** | `Scene Name`, `Author`, `Description`, and current file `Location`. |
| **Simulation Parameters** | **`Mode`** (`des`, `abm`, `cfd`, `hybrid`), **`Duration`**, **`Warmup`** (period excluded from steady-state KPI stats), **`Random Seed`** (ensures bit-for-bit reproducible replications), and **`Time Unit`**. |
| **Execution Backend** | Choose serial `SimDES` execution or multi-threaded conservative PDES (`SimDES PDES`), plus crowd algorithm selection (`csm_v3`, `ttc`, `gcf`, `sfm_viscous`, `fmm`, `mlecm`). |
| **Default Product Entity** | Configure default dimensions, mass/color metadata, and attributes attached to entities generated when no custom source override is set. |
| **Spatial Levels, Bounds & Blueprints** | Add/edit floor levels (`Elev Z`, `Height`, `Vis`), attach per-level calibrated 2D blueprint image underlays (`.png`, `.jpg`, `.webp`, `.svg` with **2-Point Canvas Calibration**, opacity, and `.hermes` bundling) or import 2D ASCII `.dxf` floorplans via **File → Import 2D CAD / Blueprint**, **`Shift elements when level elevation changes`**, and scene outer `X/Y/Z` spatial bounds. |

## 2. Element Inspector — All 6 Tabs

Every element shares a consistent **Pinned Header** (color swatch, editable name/rename trigger `++f2++`, `kind` badge, **Undock** button), **6 Underlined Tabs**, scrollable body, and **Pinned Footer** (`Duplicate`, `Delete`).

![Unified 6-Tab Element Inspector](../assets/studio-guide/04_inspector_six_tabs.png)

*Selecting any element on the canvas opens its header, 6-tab bar (`Process`, `Geometry`, `Ports`, `Rules`, `Hooks`, `Live`), and parameter editor.*

=== "1. Process"

    Configures physical capacity, stochastic distributions, kinematics, failures, and domain parameters:

    - **Stochastic Distributions:** Select `constant` / `deterministic`, `exponential`, `erlang` ($k, \mu$), `weibull` (`shape`, `scale`, optional `loc`), `lognormal` (`mean`/`std` or `meanlog`/`stdlog`), `gamma` (`shape`, `scale`), `normal`, `triangular`, or time-varying `NHPP` schedules with live embedded **Distribution Sparkline** preview.
    - **MTBF / MTTR Failures:** Enable `MTBF_MTTR` on stations/conveyors to model stochastic breakdowns (`Mean Time Between Failures` and `Mean Time To Repair`).
    - **Conveyors, Racks & Fleets:** Configure conveyor length/speed/ZPA zones (`free_flow`, `accumulating`, `indexing`), `storage_rack` dimensions (`bays`, `levels`, `depth`), `by_sku_zone` ABC slotting, and `min_dwell_sec`, or link a `transporter` fleet (`:automatic` vs. `:manual` + driver `resource_pool`) onto a `path_network`.
    - **Failure Clocks & Preemption:** Add multiple generalized failure profiles (`operating_time` wear-and-tear, `calendar_time`, `cycle_count`) with `preempt_resume`, `preempt_restart`, or `finish_current` and `Pause during off-shift`.
    - **Path Network Matrix & Entity Docks:** On a `path_network` element, inspect edges (`1W` / `2W`), toggle bidirectional access directly inside the interactive **Connectivity Matrix**, and review bound access-face docks (`follow_entity`, `approach_yaw_rad`).
    - **Zero-Restart Display Edits vs. Restart Required Banner:** Visual styling, label/stat settings, hide/lock toggles, queue visual stacking options, and appearance-only product type changes apply **immediately** while running or paused without resetting the run. True physics or structural edits (badged in amber) display a non-blocking **Restart Required** banner and switch **`▶ Run`** to **`↻ Restart`** (automatically cleared on Reset, Restart, or Undo back to the running state).

=== "2. Geometry"

    Controls exact 2D and 3D spatial placement:

    - **Transform:** `X`, `Y`, `Z` coordinates, heading rotation (degrees), and `Length` / `Width` / `Height` bounds.
    - **Floor Assignment:** Assign the element to a configured Spatial Level so toggling floor `Vis` or shifting `Elev Z` updates 2D & 3D views cleanly.
    - **Waypoints & Polygons:** Edit conveyor centerline spline control points or `walkable_room` polygon vertices numerically (or drag visually in 2D/3D).
    - **2D/3D Geometry Library, Custom `.glb`/`.gltf` Models & Visibility:** Choose from redesigned industrial 3D station models (`3D Preset`, grouped by recommended vs. full library geometries such as `cnc_enclosure`, `popup_wheel_sorter`, `swing_arm_diverter`, `roller_buffer`, `fids_billboard`, and `schedule_board`), select an explicit `2D Preset` footprint (or `auto`), or bind a workspace **Custom 3D Mesh (`.glb` / `.gltf`)** with automatic floor-aligned normalization, yaw offset (`Mesh Rotation`), and safe fallback if missing. Toggle **Visible in 3D** on any element (including logical `Shift Schedule` totems).
    - **Live Motion & State Overlays:** Control 3D live feedback per station: toggle **State Indicator** (live 7-state Andon beacon towers and status rims with pulsing failure/alarm strobes, also scriptable via `set_andon_state!` / `clear_andon_override!`), **Animate Belt** and **ZPA Zone Lights** (`Auto` / `Always On` / `Off`, also scriptable via `set_conveyor_zpa_overlay!`) on conveyors, **Animate Diverter Arm** on `swing_arm_diverter` sorters, and **Control Area Glow** on `path_network` intersections.
    - **Accent Color Swatches & Format Painter:** Pick from curated industrial accent colors with 1-click **Reset** (synced across 2D and 3D). Multi-select stations to apply **Batch Visual Appearance** changes with single-step Undo, or right-click to **Copy / Paste Visual Style** across 2D and 3D viewports.
    - **Queue Visual Layout & Overflow:** On queues, choose **`Item Layout`** (`Line`, `Multi-Lane Grid`, or `Stack`), **`Overflow Display`** (`Stack Capped`, `Flat Capped`, `Extend Line`), **`Max Visual Layers`**, and **`Item Spacing (m)`** (`0.14 m` default) with a live inline visual-capacity hint. Deep queues cap displayed boxes cleanly with an exact **`+N`** overflow badge in both 2D and 3D while always keeping any selected item visible.
    - **2D Canvas Label & Stat Style:** Override font family (`Sans`, `Mono`, `Serif`), font weight, **Name Size**, **Stat Size**, **`Theme Default (Auto)`** or custom colors, and reset dragged label offsets.

=== "3. Ports"

    Manages typed dynamic ports on standard elements and flattened Subgraphs:

    - **Port Directions & Types:** Add/inspect `input`, `output`, and `signal` ports with explicit data types and priority ordering (`slot_order` 1..N).
    - **Port Diagnostics:** Quickly spot unconnected required ports or type mismatches before running.

=== "4. Rules"

    Configures zero-code branching, sequence-dependent setups, failure rules, and path connectivity:

    - **Sequence-Dependent Changeover Matrix:** Specify SKU attribute key (`sku`), **Charge setup on first part**, and rule rows (`__init__ -> A`, `A -> B`, `* -> *`).
    - **Diverter & Routing Rules:** Configure `probabilistic` weights, `round_robin`, `shortest_queue`, `lowest_utilization`, `most_free_capacity`, `sequence_pattern`, or visual `attribute_rules` (`==`, `!=`, `<`, `<=`, `>`, `>=`) plus `blocked_behavior` (`block_upstream`, `reroute_open`, `overflow_port`). See [Queue vs. Diverter](catalog-and-components.md#queue-vs-diverter) for when to use a Diverter instead of a Queue or `on_exit` hook.
    - **Attribute Rule Builder:** Stamp custom attributes onto entities at arrival or departure without writing Julia hooks.

    ![Failure Profiles & Changeover Matrix in Rules Tab](../assets/studio-guide/09_inspector_failures_changeovers.png)

    *The `Rules` tab on `srv_cnc` combining an `operating_time` breakdown profile (`preempt_resume`) with the visual **Sequence-Dependent Changeover Matrix**.*

=== "5. Hooks"

    Attaches custom Julia `HermesAPI` behavior to element lifecycle events (`on_entry`, `on_service_start`, `on_service_complete`, `on_exit`, `on_pull`, `on_event`, or `on_trip`):

    - **`Call Function` Binding (Default):** Keep **`Call Function`** selected and **`Enable`** checked. Pick an existing function from `scripts/hooks.jl`, or click **`+ New Function`** to generate a documented `(station, item, sim)` stub and jump straight to Script Studio.
    - **`Dry-Run` & `Def` Jump:** Click **`Dry-Run`** to test the bound function immediately against mock inputs, or click **`Def`** to jump directly to its definition line.

=== "6. Live (Telemetry)"

    Turns into **`● Live`** with real-time execution metrics while a simulation is running:

    - **7-State Residency & Utilization Bar:** Displays active state (`Working`, `Setup`, `Wait Resource`, `Starved`, `Blocked`, `Failed`, `Off-Shift`) and live utilization percentage (`0–100%`).
    - **KPI Readouts:** Queue occupancy, rack fill %, fleet jobs, completed count, mean waiting time, and instantaneous throughput.
    - **Crowd LOS & Doorway Hydrographs:** On `waiting_zone` and `walkable_room` blocks, inspect real-time occupancy, density ($\text{ped/m}^2$), and color-coded **Fruin Level of Service (LOS A–F)**; on `snake_queue`, track serpentine fill, mean wait, balking, and reneging; on `exit_goal` and `hybrid_gate`, monitor live doorway crossing counts, flow rate ($\text{ped/s}$), specific flow ($J_s = J / b$), and a binned hydrograph sparkline.
    - **Runtime Overrides:** Adjust `runtime_editable` parameters (such as conveyor speed or blocking a path node) live mid-run and observe downstream response immediately.

## 3. Product & Carrier Types (`entity_types`) & 3D Pallet Packing

Define reusable product (`part`) and carrier (`carrier`, such as pallets or totes) blueprints directly in your scene from the **Product & Carrier Types** section in the **Outliner** (click **`+ Type`**):

- **3-Tab Blueprint Editor, Custom `.glb`/`.gltf` Meshes & Live 3D Turntable:** Customize physical **`L × W × H`** dimensions, **9 built-in 2D/3D shapes** (`box`, `carton`, `crate`, `tray`, `pcb_board`, `bottle`, `cylinder`, `tote`, `pallet`), or attach a custom **`.glb`/`.gltf` 3D mesh** (auto-centered, hardware-instanced via GPU `MultiMesh` pools for 1,000+ smooth flowing parts, and packed automatically into `assets/meshes/` inside portable `.hermes` bundles), along with color, material finish, **`weight_kg`**, **`conveyor_pitch_m`**, **`stackable`**, and default spawn attributes while previewing the part on a live 3D turntable. You can also swap an individual flowing item's mesh dynamically mid-run via `HermesAPI` (`set_custom_mesh!` / `clear_custom_mesh!`).
- **Station Bindings:** Bind an entity type on **Source** (spawned item type), **Server** (`output_entity_type` to transform a part into a new product type after processing), and **Combiner** (`output_entity_type` + carrier packing).
- **Automatic 3D Pallet Packing:** On carrier types, define a **`load_volume`** (`L × W × H`) and max payload weight. Setting a Combiner's **`Packing Capacity Mode`** to **`Auto from Carrier Volume`** automatically computes how many child parts fit cleanly in 3D (testing 90° orientation and weight limits), places unstretched children onto the pallet, and warns if BOM quantities exceed physical capacity.

## 4. Live Item Tracing & Per-Instance Editing

While a simulation is **running or paused**, click any active product in the **2D Canvas**, **3D Viewport**, or **Outliner** (including individual items packed inside a pallet or carrier) to open the **Live Item Inspector**:

- **One-Click Visual Trace Debugging:** Recolor an individual item using **6 quick trace swatches** or a full color picker (plus **Reset** to restore its type blueprint color) to follow a specific part through queues, diverters, and bottlenecks.
- **Live Attribute & Geometry Overrides:** Override the item's `entity_type`, 3D shape, material finish, `L × W × H` dimensions, priority, weight, or custom attributes immediately—even while paused, with instant viewport refresh and without resetting the simulation.

## 5. Safe Element Renaming (`++f2++`)

Press **`++f2++`** while an element is selected to focus its ID/name field. Renaming an element through the Inspector updates all references safely across connections, flow graphs, `ControlNetwork` interlocks, and Outliner entries in one atomic operation.

Next: wire nodes, dynamic ports, subgraphs, and PLC interlocks in [Flow Graphs, Subgraphs & Control Networks](flow-graphs-and-subgraphs.md).
