# Tutorial 7: Warehouse Racks, Fixed Path Networks, AGVs & Manual Forklifts

<span class="hermes-badge hermes-badge--mature">Intralogistics GUI + Path Editor · V2.2c</span>
<span class="hermes-badge hermes-badge--community">Estimated Time: ~30 min</span>

Material handling failures almost always hide in interactions: an autonomous AGV fleet runs low on battery and stalls inbound staging, a `4x3x1` storage rack fills fast-moving SKU A zones unevenly, or a single manual forklift freezes because all qualified drivers from the shared `Resource Pool` are tied up inspecting outbound pallets. In this tutorial you will build a complete warehouse with three independent **Path Networks**, **Entity Access-Face Docking**, a **3D Storage Rack**, **Shared Operators**, and **AGV + Forklift Fleets**.

## What You Will Learn

- **Domain & Theory:** Why fixed guidepath Dijkstra/A* routing beats crowd simulation for vehicles, double-resource constraints (`:manual` forklift + licensed `Resource Pool` driver), 3D slotted rack dwell & ABC zoning, and battery/charging duty cycles.
- **HERMES Studio:** Using the **Node-First 5-Mode Path Editor (`1–5`)**, snapping dock nodes to entity access faces (`follow_entity`), editing `1W`/`2W` edges in the **Connectivity Matrix**, linking **Wire `Requires Transporter`**, and testing live aisle blocking.

## Downloads & Prerequisites

- **Starter Pack:** [t07_warehouse_starter.scenespec.json](../assets/tutorials/t07_warehouse_starter.scenespec.json) *(Receiving Dock, Staging Queue, High-Bay Rack, Shipping QC Station, and Outbound Trailers)*
- **Completed Reference:** [t07_warehouse_completed.hermes](../assets/tutorials/t07_warehouse_completed.hermes) *(also pre-installed under **Examples -> Warehouse AGV, Manual Forklift & Shared Operators (V2.2c)**)*
- **Recommended Reading:** [Material Handling & Networks](../concepts/material-handling-and-networks.md)

## Warehouse Layout & Disconnected Networks

```mermaid
flowchart LR
    SRC["src_inbound (6.5 s)"] --> QREC["q_receiving [on_entry SKU_A/SKU_B]"]
    QREC -->|"Wire Transport: agv_fleet (net_agv_loop, 1-Way + Charger)"| RACK["rack_main (4x3x1 ABC Zone, 6 s min dwell)"]
    RACK -->|"Wire Transport: forklift_fleet (net_forklift_aisle + pool_drivers)"| SHIP["srv_shipping (3.5 s + maint repair)"]
    SHIP --> SNK["snk_dispatch"]
    DRV["pool_drivers (cap 2, forklift_lic + inspect)"] -.->|"Drives Forklift + Assists Shipping"| SHIP
    TECH["pool_techs (cap 1, maint, net_walkway)"] -.->|"Walks to Repair Scanner Jams"| SHIP
```

![Tutorial 7 Path Network Editor, Docks & Matrix](../assets/tutorials/t07_01_warehouse_path_docking_2d.png)

*Three dedicated guidepath networks in **2D Path Edit** mode with entity access-face docks (`follow_entity`) and interactive `1W`/`2W` Connectivity Matrix.*

---

## Step-by-Step Build & Path Network Authoring

=== "1. Build Three Dedicated Path Networks (`2D Path Editor`)"

    Open [t07_warehouse_starter.scenespec.json](../assets/tutorials/t07_warehouse_starter.scenespec.json). From **Catalog -> Material Handling**, place three **`Path Network`** blocks and switch between them using the top **2D Path Editor** network switcher (`1` Select, `2` Add Node, `3` Connect 1-Way, `4` Connect 2-Way, `5` Chain):

    1. **`net_agv_loop`** (`default_speed_mps = 2.1`, color `#0ea5e9`):
       - Place `agv_home` (`role = home_park`) at `(6.5, 6.2)` and `agv_charge` (`role = charge_station`) at `(9.4, 6.5)`.
       - Click **`2` Add Node** and hover near `q_receiving`'s **East/Right face** to snap dock node `agv_q_dock` (`pickup_outfeed`, `follow_entity = true`) and near `rack_main`'s **Front/North-West face** to snap `agv_rack_dock` (`dropoff_infeed`, `follow_entity = true`).
       - Use **`3` Connect 1-Way** to chain the main one-way loop `agv_home -> agv_q_dock -> agv_rack_dock -> agv_home` (`1W`), then **`4` Connect 2-Way** to link the charger spur `agv_rack_dock <-> agv_charge <-> agv_home` (`2W`).
    2. **`net_forklift_aisle`** (`default_speed_mps = 2.4`, color `#f59e0b`):
       - Place `fl_home` (`20.5, -1.5`), dock `fl_rack_dock` on `rack_main`'s East face, and `fl_ship_dock` on `srv_shipping`'s Left face, connected as a **`2-Way` (`2W`)** triangle via **Process -> Connectivity Matrix** or mode `4`.
    3. **`net_walkway`** (`default_speed_mps = 1.6`, color `#10b981`):
       - Place `wk_home` (`27.5, -1.5`) and dock `wk_ship` on `srv_shipping`'s Back face (`2W`).

    *(Tip: Try dragging `rack_main` slightly in 2D and pressing Undo (`++ctrl+z++`): notice both `agv_rack_dock` and `fl_rack_dock` stay rigidly glued to the rack's access faces!)*

=== "2. Add Resource Pools, AGVs & Manual Forklift"

    1. **Resource Pools (Catalog -> Resources & Labor):**
       - `pool_drivers`: `Capacity = 2`, `Skills = forklift_lic, inspect`, `Path Network = net_forklift_aisle`, `Home Node = fl_home`, `Walk Speed = 1.5 m/s`.
       - `pool_techs`: `Capacity = 1`, `Skills = maint`, `Path Network = net_walkway`, `Home Node = wk_home`, `Walk Speed = 1.7 m/s`, `Preemption = preempt_resume`.
    2. **Automatic AGV Fleet (`transporter`):**
       - `agv_fleet`: `Operation Mode = automatic`, `Archetype = agv`, `Fleet Size = 2`, `Path Network = net_agv_loop`, `Home Node = agv_home`, `Empty = 2.2 m/s`, `Loaded = 1.7 m/s`, `Battery Enabled = true` (`45 Wh`, `Low % = 68%`, `Resume % = 95%`).
    3. **Manual Forklift (`transporter`):**
       - `forklift_fleet`: `Operation Mode = manual`, **`Driver Pool = pool_drivers`**, **`Required Skill = forklift_lic`**, `Driver Stay Grace = 2.0 s`, `Archetype = forklift`, `Fleet Size = 1`, `Path Network = net_forklift_aisle`, `Home Node = fl_home`.
    4. **Wire Transport Connections & Shipping Resources:**
       - Connect `q_receiving -> rack_main` and check **`Requires Transporter`** = `agv_fleet` in Connection properties.
       - Connect `rack_main -> srv_shipping` and set **`Requires Transporter`** = `forklift_fleet`.
       - On `srv_shipping`, open **Rules** to add failure mode `scanner_jam` (`operating_time`, `TTF = 45 s`, `TTR = 8 s`, `preempt_resume`) and add **Resource Requirements**: `process -> pool_drivers (inspect)` and `repair -> pool_techs (maint, preempt = true)`.

=== "3. Scripting in Script Studio (`hooks.jl`)"

    Bind two concise hooks via **`Hooks -> + New Function`** to assign alternating SKUs (`SKU_A` for fast bays 1–2, `SKU_B` for bays 3–4, plus gold vs. blue pallet coloring) and track real-time fleet telemetry gauges:

    ```julia
    function on_entry_q_receiving(station, item, sim)
        seq = inc_global!(:pallet_seq)
        sku = isodd(seq) ? "SKU_A" : "SKU_B" # (1)
        set_attr!(item, :sku, sku)
        set_attr!(item, :visual_shape, "pallet")
        set_color!(item, sku == "SKU_A" ? (0.85, 0.66, 0.35) : (0.25, 0.68, 0.92)) # (2)
        return nothing
    end

    function on_ship_complete_srv_shipping(station, item, sim)
        n_done = increment_counter!(:pallets_shipped)
        set_gauge!(:rack_fill_pct, round(rack_fill_ratio(:rack_main) * 100.0; digits=1)) # (3)
        set_gauge!(:agv_jobs_done, transporter_completed_jobs(:agv_fleet))
        set_gauge!(:forklift_jobs_done, transporter_completed_jobs(:forklift_fleet))
        set_gauge!(:driver_pool_util_pct, round(resource_utilization(:pool_drivers) * 100.0; digits=1))
        if mod(n_done, 5) == 1
            log_event!("[SHIP] Pallet #$(n_done) ($(attr(item, :sku, "?"))) shipped at t=$(round(sim.time; digits=1))s")
        end
        return nothing
    end
    ```

    1. Alternates `SKU_A` and `SKU_B` so `rack_main` places pallets into ABC bays `1–2` vs. `3–4` automatically.
    2. Colors pallets directly in 3D so ABC slotting inside the `4x3x1` rack is visually obvious!
    3. Records custom fleet, rack, and operator gauges for SimPlot and Replications.

=== "4. Run in 3D & Test Live Aisle-Blocking `A*` Detours"

    1. Switch to **`3D`**, click **▶ Run**, and open **`Charts`** (`chart_warehouse_kpis`).
    2. Watch gold (`SKU_A`) and blue (`SKU_B`) pallets carried by green/blue AGVs into `rack_main` bays `1–2` and `3–4`, AGVs peeling off along the spur to recharge when hitting `68%`, licensed drivers boarding `forklift_fleet`, and technicians walking along `net_walkway` whenever a scanner jam occurs.
    3. Run **`Tools -> Run Replications & CIs`** (`4` replications, `Horizon = 240 s`) to inspect the auto-shown **Shared Resources & Transporter Fleets** CI table alongside `srv_shipping`'s 7-state breakdown.

![Tutorial 7 3D High-Bay Rack, AGV & Forklift Simulation](../assets/tutorials/t07_02_warehouse_3d_rack_agv.png)

*Live 3D warehouse showing `agv_fleet` feeding slotted `SKU_A`/`SKU_B` bays on `rack_main`, licensed `pool_drivers` operating `forklift_fleet`, and technician repair walkways.*

![Live Path Network Node Blocking & A* Reroute](../assets/media/05_path_aisle_reroute.gif)

*Toggling a path node `Blocked` mid-run visually highlights the closed segment in red and triggers immediate `A*` detour recalculation ([download MP4](../assets/media/05_path_aisle_reroute.mp4)).*

![Tutorial 7 Fleet & Shared Operator Replications](../assets/tutorials/t07_03_warehouse_fleet_kpis.png)

*`Run Replications & CIs` auto-surfacing **Shared Resources & Transporter Fleets** (`agv_fleet`, `forklift_fleet`, `pool_drivers`, `pool_techs`) alongside 7-state QC station stats.*

---

## Checkpoint Verification Table

| Resource / Station Metric | Verified Baseline (`4` seeds, `240 s` run) | What It Validates |
| :--- | :--- | :--- |
| **`agv_fleet` Completed Jobs & Distance** | **`25.0 jobs` / `492.8 m`** | Automatic AGVs dispatch along `1W` loop + `2W` charger spur |
| **`forklift_fleet` Completed Jobs & Distance** | **`22.2 jobs` / `371.2 m`** | Manual forklift successfully seizes driver from `pool_drivers` |
| **`pool_drivers` Utilization (%)** | **`87.1%`** (driving + QC inspection) | Shared multi-skill labor resource contention |
| **`srv_shipping` 7-State Sum** | `Working + Wait Resource + Failed + Starved = 100%` | Exact operator wait and maintenance preemption accounting |

## Experiment & Explore Challenges

1. **Starve the Forklift by Cutting Drivers (`2 -> 1`):** Drop `pool_drivers` `Capacity` from `2` to `1` and watch `forklift_fleet` accrue **`Waiting Driver %`** whenever shipping QC is busy inspecting a pallet!
2. **Block a Charging Spur Node Live:** In **2D** while running, select `net_agv_loop`, click a spare node, and toggle **Blocked** (`red`) to verify A* pathfinding reroutes around closed nodes cleanly.
