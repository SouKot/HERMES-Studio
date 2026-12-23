# Guided Modeling Tutorials (`v0.2.0-beta`)

These eight progressive tutorials walk you through building, scripting, and verifying complete models inside HERMES Studio. Each tutorial starts from intuition and exact theory, steps through GUI and Script Studio authoring cleanly, and closes with quantitative **Checkpoint Verification Tables** tested automatically in CI.

## Curriculum Overview

| # | Tutorial | Level & Mode | Concepts & `v0.2.0` Features | Starter & Completed Packs |
| :---: | :--- | :--- | :--- | :--- |
| **1** | **[3-Stage Manufacturing Cell](01-manufacturing-cell-gui.md)** | ~15 min · **Zero Code (GUI)** | ZPA conveyors, MTBF/MTTR, Little's Law ($L = \lambda W$), **Run Replications & CIs** | [Starter JSON](../assets/tutorials/t01_cell_starter.scenespec.json) · [Completed JSON](../assets/tutorials/t01_cell_completed.scenespec.json) |
| **2** | **[Priority Routing & Conveyors](02-hermesapi-routing-and-conveyors.md)** | ~20 min · **Script Studio (`Call Function`)** | `Call Function` hooks (`+ New Function`), `Dry-Run`, `route_to!`, invariants, live `Ctrl+S` hot-swap | [Starter JSON](../assets/tutorials/t02_routing_starter.scenespec.json) · [Completed Bundle](../assets/tutorials/t02_routing_completed.hermes) |
| **3** | **[Coupled Crowd + DES Terminal](03-coupled-crowd-des-terminal.md)** | ~25 min · **Multi-Paradigm (`SimCrowd` + `SimDES`)** | `walkable_room`, `crowd_spawner`, `hybrid_gate` unlatch, CAD Zones, RiMEA Test 4 | [Starter JSON](../assets/tutorials/t03_terminal_starter.scenespec.json) · [Completed JSON](../assets/tutorials/t03_terminal_completed.scenespec.json) |
| **4** | **[Open 3-Node Jackson Network](04-jackson-network-zero-code-vv.md)** | ~20 min · **Zero Code (GUI + V&V)** | Probabilistic `Diverter`, rework loopback, traffic equations, 20-seed 95% CIs | [Starter JSON](../assets/tutorials/t04_jackson_starter.scenespec.json) · [Completed JSON](../assets/tutorials/t04_jackson_completed.scenespec.json) |
| **5** | **[Manufacturing Line & Bottlenecks](05-manufacturing-line-shifts-changeovers-bottlenecks.md)** | ~25 min · **GUI + 2 Script Studio Hooks** | `Shift Schedule`, Changeover Matrix, operating-time wear, 7-state SimPlot stacked bar | [Starter JSON](../assets/tutorials/t05_line_starter.scenespec.json) · [Completed Bundle](../assets/tutorials/t05_line_completed.hermes) |
| **6** | **[Kitting, QC Diverter & Depalletizing](06-kitting-qc-diverter-depalletizing.md)** | ~25 min · **GUI + Script Studio Hooks** | `Combiner` BOM packing, `Diverter` `attribute_rules` + overflow, `Separator` unpacking | [Starter JSON](../assets/tutorials/t06_kitting_starter.scenespec.json) · [Completed Bundle](../assets/tutorials/t06_kitting_completed.hermes) |
| **7** | **[Warehouse Racks, AGVs & Forklifts](07-warehouse-racks-agv-forklifts-operators.md)** | ~30 min · **GUI + Minimal Hooks** | 3D `Storage Rack`, `Path Network` face docking + 1W/2W matrix, `:automatic` AGV vs. `:manual` forklift + `Resource Pool` | [Starter JSON](../assets/tutorials/t07_warehouse_starter.scenespec.json) · [Completed Bundle](../assets/tutorials/t07_warehouse_completed.hermes) |
| **8** | **[Project Folders & Custom SLA KPIs](08-project-folders-hooks-custom-kpis.md)** | ~25 min · **Project Folder + `kpis.jl`** | Git-friendly Project Folders, multi-module Julia scripting, `Dry-Run`, custom KPIs in **`Select KPIs...`** & CSV | [Starter Bundle](../assets/tutorials/t08_project_starter.hermes) · [Completed Bundle](../assets/tutorials/t08_project_completed.hermes) |

Also explore all 10 built-in material handling experiments in **[Conveyor Labs Guide](conveyor-labs.md)** (**Examples -> Conveyor Lab**).

## How to Open Tutorial Downloads in HERMES Studio

- **`.scenespec.json` files:** Download locally, then click **File -> Open Scene...** (`++ctrl+o++`) in HERMES Studio.
- **`.hermes` portable bundles:** Download locally, then click **File -> Import Portable Bundle (`.hermes`)...** and choose a folder to unpack the self-contained Project Folder (`hermes.project.json`, `model.scenespec.json`, and `scripts/*.jl`).
- **Completed references inside Studio:** Tutorials 4, 5, 6, 7, and 8 are also accessible one click away under **Examples** inside the desktop app.

!!! tip "New to Discrete-Event Simulation?"
    Read [Simulation in 15 Minutes](../concepts/simulation-in-15-minutes.md) first so queueing dynamics, Little's Law, and 7-state bottlenecks click immediately as you build.
