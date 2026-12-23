# HERMES Studio Example Models

All models below are licensed under the **MIT License** (see [`../LICENSE`](../LICENSE)) and verified against **HERMES Studio Community Edition (`v0.2.0-beta`)**.

To open any model in Studio: launch `./hermes` (or `hermes.exe`), click **File → Open**, and select the `.scenespec.json`, `.scenespec`, or `.hermes` bundle file.

## Guided Tutorial Packs (`examples/tutorials/`)

Pair with the step-by-step guides at [https://soukot.github.io/HERMES-Studio/tutorials/](https://soukot.github.io/HERMES-Studio/tutorials/).

| File | Tutorial | Stage |
| :--- | :--- | :--- |
| `tutorials/t01_cell_starter.scenespec.json` | 1. Manufacturing Cell & Bottleneck Study (GUI only) | Starter |
| `tutorials/t01_cell_completed.scenespec.json` | 1. Manufacturing Cell & Bottleneck Study (GUI only) | Completed |
| `tutorials/t02_routing_starter.scenespec.json` | 2. Priority Routing & Conveyors (`HermesAPI`) | Starter |
| `tutorials/t02_routing_completed.{scenespec.json,hermes}` | 2. Priority Routing & Conveyors (`HermesAPI`) | Completed |
| `tutorials/t03_terminal_starter.scenespec.json` | 3. Coupled Crowd Egress + DES Terminal | Starter |
| `tutorials/t03_terminal_completed.scenespec.json` | 3. Coupled Crowd Egress + DES Terminal | Completed |
| `tutorials/t04_jackson_starter.scenespec.json` | 4. Open 3-Node Jackson Network (Zero-Code) | Starter |
| `tutorials/t04_jackson_completed.scenespec.json` | 4. Open 3-Node Jackson Network (Zero-Code) | Completed |
| `tutorials/t05_line_starter.scenespec.json` | 5. Shifts, SKU Changeovers & 7-State Bottlenecks | Starter |
| `tutorials/t05_line_completed.hermes` | 5. Shifts, SKU Changeovers & 7-State Bottlenecks | Completed |
| `tutorials/t06_kitting_starter.scenespec.json` | 6. Kitting Combiner, Diverter & Separator Cell | Starter |
| `tutorials/t06_kitting_completed.hermes` | 6. Kitting Combiner, Diverter & Separator Cell | Completed |
| `tutorials/t07_warehouse_starter.scenespec.json` | 7. Warehouse AGVs, Forklift, Racks & Path Docking | Starter |
| `tutorials/t07_warehouse_completed.hermes` | 7. Warehouse AGVs, Forklift, Racks & Path Docking | Completed |
| `tutorials/t08_project_starter.hermes` | 8. Project Folder, Hooks & Custom SLA KPIs | Starter |
| `tutorials/t08_project_completed.hermes` | 8. Project Folder, Hooks & Custom SLA KPIs | Completed |

## Showcase Models (`examples/showcase/`)

| File | Domain & Maturity | Description |
| :--- | :--- | :--- |
| `showcase/t04_jackson_network.scenespec.json` | **DES & Queueing · V&V Mature** | Analytical open 3-node Jackson network verifying steady-state utilization and Little's Law WIP. |
| `showcase/v22a_manufacturing_line_bottlenecks.scenespec.json` | **DES & Lean Mfg · V&V Mature** | Shifts, sequence-dependent SKU changeovers, operating-time wear, and 7-state bottleneck breakdown. |
| `showcase/v22b_kitting_sorting_rework_cell.scenespec.json` | **DES Flow Control · V&V Mature** | `combiner` palletizing, attribute-rule `diverter` sorting, and `separator` depalletizing cell. |
| `showcase/v22c_warehouse_agv_forklift_operators.scenespec.json` | **Material Handling · V&V Mature** | High-bay `storage_rack`, shared `resource_pool` crews, `path_network` docking, and AGV/forklift fleets. |
| `showcase/t08_project_custom_kpis.scenespec.json` | **Scripting & CIs · V&V Mature** | Scripted custom SLA/rework KPIs tracked across parallel replication seeds with 95% Student-$t$ CIs. |
| `showcase/four_zone_smart_fulfillment_plant.scenespec` | **DES & ZPA Conveyors · V&V Mature** | Four-zone fulfillment and vision QA plant with accumulating sorting conveyors and packing stations. |
| `showcase/airport_terminal_showcase.json` | **DES + Crowd · V&V Mature** | Multi-story international airport arrivals concourse coupled via escalators and `transfer_station` baggage carousels. |
| `showcase/tri_paradigm_compartment_fire.scenespec.json` | **3D Fire CFD · Experimental Preview** | Preliminary tri-paradigm coupling demo (DES baggage + crowd evacuation + buoyant smoke preview on CPU). Not cleared for life-safety or regulatory decisions. |
