# Guided Modeling Tutorials

These three progressive tutorials walk you through building, scripting, and verifying complete HERMES models from scratch — moving from **zero-code GUI layout**, to **live hot-swappable `HermesAPI` scripting**, to **multi-paradigm pedestrian + DES terminal coupling**.

## Learning Path Overview

| Tutorial | Scope & Length | Key Concepts Taught | Starter & Completed Packs |
| :--- | :--- | :--- | :--- |
| **[1. 3-Stage Manufacturing Cell](01-manufacturing-cell-gui.md)** | ~15 min · **Zero Code (GUI)** | 2D/3D layout, ZPA accumulating conveyor, MTBF/MTTR breakdowns, SimPlot utilization charts, Little's Law & bottleneck check | [Starter JSON](../assets/tutorials/t01_cell_starter.scenespec.json) · [Completed JSON](../assets/tutorials/t01_cell_completed.scenespec.json) |
| **[2. Priority Routing & Conveyor Control](02-hermesapi-routing-and-conveyors.md)** | ~20 min · **Script Studio (`HermesAPI`)** | Shared Script Modules, `on_exit` / `on_entry` hooks, `:out_signal` gauge & invariants, **live `Ctrl+S` mid-run hot-swap** | [Starter JSON](../assets/tutorials/t02_routing_starter.scenespec.json) · [Completed JSON](../assets/tutorials/t02_routing_completed.scenespec.json) |
| **[3. Coupled Terminal Egress & Checkpoint](03-coupled-crowd-des-terminal.md)** | ~25 min · **Multi-Paradigm (`SimCrowd` + `SimDES`)** | `hybrid` mode, `walkable_room`, `crowd_spawner`, `hybrid_gate` throttling + emergency unlatch surge, Fruin LOS & RiMEA clearance | [Starter JSON](../assets/tutorials/t03_terminal_starter.scenespec.json) · [Completed JSON](../assets/tutorials/t03_terminal_completed.scenespec.json) |

## How to Open a Tutorial Pack in HERMES Studio

1. Right-click (or download) either the **Starter** or **Completed** `.scenespec.json` file above and save it locally.
2. Launch HERMES Studio (`./hermes` on Linux or `hermes.exe` on Windows — see [Installation](../getting-started/installation.md)).
3. Click **File -> Open Scene...** (`++ctrl+o++`) and pick the downloaded `.scenespec.json` file.

!!! tip "Use Starters to Build Step-by-Step, Completed Files to Compare Checkpoints"
    Each tutorial starts from a clean partial skeleton (`*_starter.scenespec.json`) so you can focus directly on the new modeling concepts without tedious boilerplate, and includes a matching `*_completed.scenespec.json` reference file to cross-check your wiring and KPI checkpoints.
