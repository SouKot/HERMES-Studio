# HERMES Studio Documentation

<span class="hermes-badge hermes-badge--community">Community Beta v0.3.0-beta</span>
<span class="hermes-badge hermes-badge--mature">DES &amp; Crowd: V&amp;V Mature</span>
<span class="hermes-badge hermes-badge--experimental">Fire &amp; Smoke CFD: Experimental Preview</span>

**HERMES Studio** is a 100% offline, zero-telemetry 3D desktop app for **discrete-event systems (DES)**, **material handling & AGV networks**, and **pedestrian crowd flow**, powered by **Julia**, **Godot 4**, and live **Dear ImGui / ImPlot** charts. Built on the registered open-source (AGPLv3) Julia packages [`SimCore.jl`](https://github.com/SouKot/SimCore.jl) and [`SimDES.jl`](https://github.com/SouKot/SimDES.jl).

<div class="grid cards" markdown>

-   **Install & Learn Simulation**

    ---

    Unpack the self-contained bundle and read *Simulation in 15 Minutes* to build the mental model from first principles.

    [:octicons-arrow-right-24: Installation](getting-started/installation.md) · [Learn Simulation](concepts/index.md)

-   **10 Guided Tutorials & Conveyor Labs**

    ---

    Build zero-code factories, Jackson V&V networks, 7-state bottleneck studies, AGV warehouses, crowd check-in banks with floor heatmaps, and 2D `.dxf` CAD + custom `.glb` scenes.

    [:octicons-arrow-right-24: Browse Tutorials](tutorials/index.md) · [Conveyor Labs](tutorials/conveyor-labs.md)

-   **Scripting, Hooks & `HermesAPI`**

    ---

    Project Folders, `.hermes` bundles, `Call Function` hooks, `Dry-Run`, 13 Studio snippets, 25 + 10 recipes, and all 357 helper signatures.

    [:octicons-arrow-right-24: Hooks Guide](scripting/hooks-guide.md) · [API Reference](scripting/api/index.md)

-   **Theory, V&V & Replications**

    ---

    Analytical queueing proofs, `58/58 MUST` crowd scorecards, multi-seed Student-$t$ confidence intervals, and benchmarks.

    [:octicons-arrow-right-24: Theory & V&V](verification/index.md) · [Benchmarks](benchmarks/index.md)

</div>

## Live Studio Showcase

*All animations below were captured directly from the live **HERMES Studio Community Edition (`v0.3.0-beta`)** binary.*

=== "1. 3D ZPA Conveyors & Live SimPlot"

    ![3D ZPA Conveyor & Live SimPlot Telemetry](assets/media/01_zpa_conveyor_simplot.gif)

    Four-zone smart fulfillment & vision QA plant running zero-pressure accumulating (ZPA) conveyors synchronized with real-time `SimPlot` curves ([download MP4](assets/media/01_zpa_conveyor_simplot.mp4)).

=== "2. Multi-Level Terminal Crowds + DES"

    ![Multi-Story Airport Terminal Crowds & Baggage Claim](assets/media/02_airport_crowd_des_3d.gif)

    Continuous two-level `SimCrowd` passenger navigation coupled via escalators and `transfer_station` carousels to `SimDES` baggage sortation ([download MP4](assets/media/02_airport_crowd_des_3d.mp4)).

=== "3. Script Studio Live Hot-Swap (`Ctrl+S`)"

    ![Script Studio HermesAPI Live Hot-Swap](assets/media/03_script_studio_hotswap.gif)

    Validating and hot-swapping an `on_entry` `HermesAPI` Julia routing hook mid-simulation without restarting the engine clock ([download MP4](assets/media/03_script_studio_hotswap.mp4)).

=== "4. 7-State Bottleneck Breakdown & Shifts"

    ![Live 7-State Bottleneck Breakdown SimPlot](assets/media/04_bottleneck_breakdown.gif)

    Manufacturing line streaming `Working`, `Setup`, `Blocked`, `Failed`, `Starved`, and `Off-Shift` percentages live inside `SimPlot` ([download MP4](assets/media/04_bottleneck_breakdown.mp4)).

=== "5. Warehouse AGVs & Live Aisle Detours"

    ![Warehouse AGV & Forklift Path Blocking Detour](assets/media/05_path_aisle_reroute.gif)

    Fixed-guidepath AGVs, manual forklifts with licensed operators, and `A*` shortest-path rerouting when an aisle node is blocked live ([download MP4](assets/media/05_path_aisle_reroute.mp4)).

## Validation Maturity Matrix

Each row shows one simulation domain, its underlying solver, release readiness badge (**`V&V Mature`** = full verification suite passing; **`Experimental Preview`** = active R&D), and headline benchmarks ([explore full Verification Hub](verification/index.md)).

| Domain | Solver Engine | Validation Status | Primary Benchmarks |
| :--- | :--- | :--- | :--- |
| **Discrete Events, Manufacturing & Replications** | `SimDES.jl` (Serial + `ConservativePDESEngine`) | <span class="hermes-badge hermes-badge--mature">V&amp;V Mature</span> | Analytical $M/M/1$, $M/M/c$ Erlang-C, Pollaczek–Khinchine, Jackson networks, 7-state bottlenecks, shifts/changeovers, multi-seed Student-$t$ CIs |
| **Conveyors, Racks & AGV / Forklift Networks** | `SimDES.jl` Intralogistics Runtime | <span class="hermes-badge hermes-badge--mature">V&amp;V Mature</span> | Zero-overlap ZPA/indexing conveyors, 3D `storage_rack` slotting, Dijkstra/A* `path_network`, `resource_pool` + `transporter` fleets |
| **Pedestrian & Terminal Crowds** | `SimCrowd` (`CSM-V3`, `TTC`, `GCF`, `SFM`, `FMM`, `MLECM`) | <span class="hermes-badge hermes-badge--mature">V&amp;V Mature</span> | `58/58 MUST` scorecard (`0` failures), Weidmann FD, Seyfried, RiMEA `T1–T15`, ISO 20414, `50k` 8T CPU (`4.45 ms/step`); `50k` CUDA GPU (`0.277 ms/step`, upcoming Pro/GPU) |
| **3D Fire & Smoke CFD** | `SimFluid` Low-Mach Solver | <span class="hermes-badge hermes-badge--experimental">Experimental Preview</span> | Preliminary Steckler compartment & Cleary detector interlock checks; full NIST FDS comparison suite queued |

## Quick Peek Across Authoring Modes

=== "Studio GUI (Zero Code)"

    1. Launch HERMES Studio and select a card from the **Welcome Hub** (for example, *4-Zone Smart Fulfillment & Vision QA Plant*).
    2. Inspect any queue, server, conveyor, or crowd spawner in **Scene Properties / Inspector**.
    3. Click **▶ Run**, tune speed in real time, and watch queue WIP, utilization, and waiting-time charts stream in **SimPlot**.

    Continue to [Getting Started: First 5 Minutes](getting-started/first-5-minutes.md).

=== "HermesAPI (Embedded Julia Scripting)"

    ```julia
    function route_priority(ctx)
        prio = attr(ctx, :priority, 0) # (1)
        if prio >= 2
            route_to!(ctx, connected_entity(ctx, :out_flow, 2)) # (2)
            increment_counter!(ctx, :express_routed)
        end
    end
    ```

    1. Reads the `:priority` attribute attached to the active flowing item (defaulting to `0` if unset).
    2. Redirects high-priority entities down the 2nd output slot (`express_server`) and can be hot-swapped live inside **Script Studio**.

    Continue to [HermesAPI Scripting Overview](scripting/index.md).

=== "Open-Core Julia (`SimDES.jl`)"

    ```julia
    using SimDES

    stats = run_mm1!(0.8, 1.0; n_arrivals = 100_000, seed = 42)
    println("Simulated mean queue wait Wq = ", round(stats.mean_wait; digits = 4))
    ```

    See [Verification & Analytical Theory](verification/math-formulations.md) and the upstream [`SimDES.jl` documentation](https://github.com/SouKot/SimDES.jl).

## System Architecture

```mermaid
flowchart LR
    GUI["Godot 4 Studio (2D / 3D / Flow / Script Studio / SimPlot)"] <--> IPC["Authenticated Local IPC Bridge"]
    IPC <--> CORE["Open-Core Solvers (SimCore.jl + SimDES.jl)"]
    IPC <--> CROWD["SimCrowd (Multi-Core CPU in Beta; CUDA GPU in Pro)"]
    IPC <--> API["HermesScripting (357 HermesAPI Helpers)"]
    IPC -. "Experimental Preview" .-> CFD["SimFluid Low-Mach CFD"]
```
