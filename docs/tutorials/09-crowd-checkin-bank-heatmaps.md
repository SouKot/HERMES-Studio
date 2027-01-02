# Tutorial 9: Airport Check-In Bank, Serpentine Queues & 3D Heatmaps

<span class="hermes-badge hermes-badge--mature">Multi-Paradigm · Flow Canvas · Live Heatmaps</span>
<span class="hermes-badge hermes-badge--community">Estimated Time: ~25 min</span>

Real pedestrian terminals rarely push passengers down a single straight corridor. Instead, arriving passengers choose dynamically between angled serpentine stanchion queues, feed into a shared bank of check-in desks staffed by a finite pool of human agents, and disperse to airside gates once served. In this tutorial you will wire a complete **zero-code** coupled Crowd + DES check-in bank in the **Flow** canvas, run it on HERMES Studio's **Gold Standard** crowd solver (`ML_ECM_IRM` + Karamouzas TTC power-law[^karamouzas2014]), and inspect congestion with live **3D Floor Heatmaps**, collective **Fruin LOS**[^fruin1971] lenses, and **individual pedestrian trace debugging**.

## What You Will Learn

- **Domain & Rigor:** Dynamic shortest-queue load balancing across rotated multi-lane serpentine queues (`+12°` and `-12°`), decoupled 3-tier crowd simulation (`Activity FSM -> ML_ECM_IRM -> TTC`), pooled staff resource constraints (`2` check-in operators serving `3` physical desks), and Fruin Level-of-Service[^fruin1971] spatial diagnostics.
- **HERMES Studio GUI:** Authoring crowd itineraries declaratively in the **Flow** canvas (`agent_source`, `agent_decide`, `agent_queue`, `agent_service`, `agent_sink`), customizing stanchion belt/post/pad colors in **Appearance**, toggling **Heatmap: Off / Fruin LOS / Density / Footfall**, and clicking individual pedestrians in 3D or 2D for trace colors, breadcrumb trails, and 3D follow-camera tracking.

## Downloads & Prerequisites

- **Starter Pack:** [t09_checkin_starter.scenespec.json](../assets/tutorials/t09_checkin_starter.scenespec.json) *(contains the `34 × 18 m` concourse hall, 36-passenger spawner, two rotated 3-lane serpentine queues, three check-in desks bound to a 2-operator `Resource Pool`, and the airside exit — with an empty Flow Canvas ready to wire)*
- **Completed Reference:** [t09_checkin_completed.scenespec.json](../assets/tutorials/t09_checkin_completed.scenespec.json) *(also pre-installed one click away under **Examples -> Airport Check-In Bank: Parallel Serpentine Queues & Heatmaps**)*
- **Recommended Reading:** [Flow Graphs & Subgraphs](../studio-guide/flow-graphs-and-subgraphs.md), [Workspaces & Viewports](../studio-guide/workspace-and-viewports.md), and the [Pedestrian Simulation Primer](../verification/crowd-verification.md#crowd-primer)

## Coupled Crowd + DES Check-In Architecture

```mermaid
flowchart LR
    SPAWN["Passenger Arrivals (36 Pax · Poisson 0.85/s)"] --> DEC{"Decision: shortest_queue"}
    DEC --> SQA["South Queue (+12 deg · 3 Lanes)"]
    DEC --> SQB["North Queue (-12 deg · 3 Lanes)"]
    SQA --> D1["Check-In Desk 1"]
    SQA --> D2["Check-In Desk 2"]
    SQA --> D3["Check-In Desk 3"]
    SQB --> D1
    SQB --> D2
    SQB --> D3
    POOL["Check-In Staff Pool (2 Operators · least_utilized)"] -. "1 Operator / Active Desk" .-> D1
    POOL -.-> D2
    POOL -.-> D3
    D1 --> EXIT["Airside Gate Exit (Remove on Exit)"]
    D2 --> EXIT
    D3 --> EXIT
```

---

## Step-by-Step Instructions

=== "1. Inspect the Starter Concourse & Rotated Serpentine Queues"

    1. Download [t09_checkin_starter.scenespec.json](../assets/tutorials/t09_checkin_starter.scenespec.json) and open it via **File -> Open Scene...** (`++ctrl+o++`).
    2. Stay in **`2D`** and explore the physical concourse elements already laid out inside `Check-In Concourse Hall` (`34 × 18 m`):
       - **`Passenger Arrivals`** (`sp_arrivals`): spawns `36` passengers via a Poisson process (`0.85 pax/s`, desired walking speed `1.34 m/s`, body radius `0.22 m`).
       - **`South Check-In Queue (+12 deg)`** (`sq_lane_a`) and **`North Check-In Queue (-12 deg)`** (`sq_lane_b`): 3-lane serpentine queues (`7.5 × 4.4 m`, `1.45 m` lane width, `0.85 m` headway) rotated symmetrically at `+12°` and `-12°`. Because HERMES computes rotated belt geometry from a single shared coordinate transform across 2D, 3D, and Julia, the 2D stanchion lines, 3D ropes, and physics barriers match to the millimeter.
       - **`Check-In Desk 1–3`** (`srv_desk_1..3`): discrete-event `Server` stations with `Triangular(2.0, 3.0, 4.2) s` service time, each requesting `1` operator from **`Check-In Staff (2 Agents)`** (`pool_checkin_agents`, `capacity = 2`, `selection_rule = least_utilized`). At most 2 of the 3 desks can actively serve simultaneously while the third waits for an operator to finish.
       - **`Airside Gate Exit`** (`ex_concourse`): `2.8 m` exit portal with `remove_on_exit = true`.
    3. Click **`South Check-In Queue (+12 deg)`** and open the Inspector's **Geometry / Appearance** controls: notice its custom crimson belt (`#dc2626`) contrasting against the sky-blue north queue (`#0284c7`). Try adjusting `Belt Color`, `Post Color`, or `Pad Color` — both 2D and 3D update live and undo cleanly with `++ctrl+z++`.
    4. Click the **ABM pill** in the bottom-right status bar to confirm the Gold Standard solver configuration:
       - **Tier 2 (Tactical):** `ML_ECM_IRM` (Explicit Corridor Map with medial-axis clearance)
       - **Tier 3 (Operational):** `TTC` (Karamouzas Time-to-Collision power-law anticipatory avoidance[^karamouzas2014])

=== "2. Wire the Dynamic Check-In Itinerary in the `Flow` View"

    In `t09_checkin_starter.scenespec.json`, physical stations exist in 2D/3D space, but passengers do not yet have a macro itinerary telling them how to choose between the two queues or which desks serve them.

    1. Click **`Flow`** in the top view bar and create a new Crowd Flow Graph named `Check-In Bank Itinerary` (ID: `flow_checkin_bank`).
    2. Add the 8 Flow Canvas nodes and bind each node's **Target Element** in the right Inspector:
       - `Agent Source` -> `sp_arrivals` (`Passenger Arrivals`)
       - `Decision` -> *(no physical target)* — set **Decision Type** to **`shortest_queue`**
       - `Agent Queue` #1 -> `sq_lane_a` (`South Check-In Queue (+12 deg)`)
       - `Agent Queue` #2 -> `sq_lane_b` (`North Check-In Queue (-12 deg)`)
       - `Agent Service` #1 -> `srv_desk_1` (`Check-In Desk 1`, arrival tolerance `1.35 m`)
       - `Agent Service` #2 -> `srv_desk_2` (`Check-In Desk 2`, arrival tolerance `1.35 m`)
       - `Agent Service` #3 -> `srv_desk_3` (`Check-In Desk 3`, arrival tolerance `1.35 m`)
       - `Agent Sink` -> `ex_concourse` (`Airside Gate Exit`, tolerance `0.55 m`)
    3. Connect the Flow Canvas graph from left to right:
       - `Passenger Arrivals` -> `Decision (shortest_queue)`
       - `Decision` -> both `South Queue` and `North Queue`
       - Both `South Queue` and `North Queue` -> all three `Check-In Desk 1`, `Check-In Desk 2`, and `Check-In Desk 3` *(fan-out dispatch allows the head of either serpentine lane to claim whichever desk frees up next with an available staff operator)*
       - All three `Check-In Desk 1–3` -> `Airside Gate Exit`
    4. Select **`Passenger Arrivals`** (`sp_arrivals`) in the Outliner and verify **`Flow Graph`** is linked to `flow_checkin_bank`. Confirm the bottom-right diagnostics pill reports **`Valid (0 errors)`**.

=== "3. Run in 3D & Inspect Live Floor Heatmaps + Collective Color Lenses"

    1. Switch to **`3D`** and click **▶ Run** (`duration = 240 s`, `seed = 42`).
    2. Watch arriving passengers automatically balance across the crimson (`+12°`) and sky-blue (`-12°`) serpentine queues, weave cleanly around every stanchion turn without clipping ropes, step forward to whichever desk acquires one of the two pooled operators, and despawn cleanly upon reaching `Airside Gate Exit`.
    3. Use the 3D viewport toolbar pills while the simulation runs:
       - Set **`Heatmap`** to **`Fruin LOS`** to project a real-time green-to-crimson congestion field directly onto the concourse floor (following Fruin Level-of-Service A–F density bands[^fruin1971]). Try **`Density`** (instantaneous `pax/m²`) and **`Footfall`** (cumulative passage intensity) to compare transient waiting hotspots against total walking corridors.
       - Set **`Crowd`** to **`Speed`**, **`State`**, or **`Fruin LOS`** to recolor the entire crowd dynamically by real-time speed ratio, itinerary phase (walking / queuing / in-service / exiting), or local crowding grade.

=== "4. Debug Individual Pedestrians (2D/3D Picking, Trails & Follow Camera)"

    When diagnosing a specific bottleneck or queue switch, aggregate charts are not enough — you want to follow one passenger from arrival to exit.

    1. Click directly on any pedestrian capsule in the **`3D`** viewport *(or switch to **`2D`** and click a pedestrian dot — both viewports support live and paused picking)*.
    2. The right Inspector switches to the **Selected Pedestrian** panel showing live coordinates, speed, active Flow node, and queue state:
       - Pick a high-contrast **Trace Color** (for example, bright magenta or gold) so that individual stands out regardless of the global `Crowd` lens.
       - Toggle **`Show 2D & 3D Breadcrumb Trail`** ON to draw a color-matched path ribbon behind that passenger in both 2D and 3D.
       - Toggle **`Follow in 3D Camera`** ON (note the pressed active button state) and press **▶ Run** to glide along smoothly behind your tracked passenger as they round the serpentine turns and approach a desk.
    3. Click **`Clear All Agent Overrides`** (or **■ Reset**) when finished to clear custom tags and trails.

---

## Checkpoint Verification Table

| Checkpoint | Verified Result (`seed = 42`, `240 s` horizon) | Engineering Meaning |
| :--- | :--- | :--- |
| **Zero-Code Validation** | `0` errors, `0` warnings (`0` scripts/hooks) | Fully declarative Crowd + DES Flow Canvas model |
| **Total Passengers Spawned / Exited** | `36` spawned / **`36` exited** (`100%`, `0` active at end) | Every passenger completes the itinerary and despawns at `ex_concourse` |
| **Check-In Desk Load Balance** | Desk 1: **`11`** · Desk 2: **`12`** · Desk 3: **`13`** served | `shortest_queue` + fair multi-queue dispatch balances all 3 desks |
| **Pooled Staff Utilization** | **`23.7%`** across `pool_checkin_agents` (`capacity = 2`) | Shared 2-operator DES pool meters all 3 physical check-in desks |
| **Physical Containment** | `0` rope-clipping or wall escapes | Shared rotated transform + `ML_ECM_IRM` + `TTC`[^karamouzas2014] + RiMEA compliance[^rimea2016] |

*(Compare directly against [t09_checkin_completed.scenespec.json](../assets/tutorials/t09_checkin_completed.scenespec.json) or open **Examples -> Airport Check-In Bank: Parallel Serpentine Queues & Heatmaps**.)*

## Challenges to Try Next

1. **Test `least_density` vs. `round_robin`:** Select the `Decision` node in the **Flow** canvas, switch `Decision Type` from `shortest_queue` to `least_density` or `round_robin`, and compare peak queue floor LOS under **Heatmap: Fruin LOS**.
2. **Add a Third Check-In Operator:** Select `Check-In Staff (2 Agents)` (`pool_checkin_agents`), raise `Capacity` from `2` to `3`, and watch how eliminating staff contention drains both serpentine queues faster.
3. **Script Live Visual FX:** Want to highlight congested floor zones or tag VIP passengers automatically from Julia? Explore the `Studio FX` helpers (`set_agent_color!`, `set_agent_trail!`, `query_floor_heatmap`, `emit_fx_callout!`) in the [Studio FX API Reference](../scripting/api/studio_fx.md).

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^karamouzas2014]: Karamouzas, Ioannis and Skinner, Brian and Guy, Stephen J. (2014). *Universal Power Law Governing Pedestrian Interactions*. Physical Review Letters, Vol. 113(23), pp. 238701. [DOI: 10.1103/PhysRevLett.113.238701](https://doi.org/10.1103/PhysRevLett.113.238701)
[^fruin1971]: Fruin, John J. (1971). *Pedestrian Planning and Design*. Metropolitan Association of Urban Designers and Environmental Planners.
[^rimea2016]: RiMEA e.V. (2016). *Guideline for Microscopic Evacuation Analysis (RiMEA Directive 3.0.0)*. Richtlinie für Mikroskopische Entfluchtungsanalysen. [https://rimea.de](https://rimea.de)

<!-- END:BIB_FOOTNOTES -->
