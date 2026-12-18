# HERMES Studio Example Models

All models below are licensed under the **MIT License** (see [`../LICENSE`](../LICENSE)) and verified against **HERMES Studio Community Edition (`v0.1.0-beta`)**.

To open any model in Studio: launch `./hermes`, click **File → Open**, and select the `.scenespec.json` or `.scenespec` file.

## Guided Tutorial Packs (`examples/tutorials/`)

Pair with the step-by-step guides at [https://soukot.github.io/HERMES-Studio/tutorials/](https://soukot.github.io/HERMES-Studio/tutorials/).

| File | Tutorial | Stage |
| :--- | :--- | :--- |
| `tutorials/t01_cell_starter.scenespec.json` | 1. Manufacturing Cell & Bottleneck Study (GUI only) | Starter |
| `tutorials/t01_cell_completed.scenespec.json` | 1. Manufacturing Cell & Bottleneck Study (GUI only) | Completed |
| `tutorials/t02_routing_starter.scenespec.json` | 2. Priority Routing & Conveyors (`HermesAPI`) | Starter |
| `tutorials/t02_routing_completed.scenespec.json` | 2. Priority Routing & Conveyors (`HermesAPI`) | Completed |
| `tutorials/t03_terminal_starter.scenespec.json` | 3. Coupled Crowd Egress + DES Terminal | Starter |
| `tutorials/t03_terminal_completed.scenespec.json` | 3. Coupled Crowd Egress + DES Terminal | Completed |

## Showcase Models (`examples/showcase/`)

| File | Domain & Maturity | Description |
| :--- | :--- | :--- |
| `showcase/four_zone_smart_fulfillment_plant.scenespec` | **DES & ZPA Conveyors · V&V Mature** | Four-zone fulfillment and vision QA plant with accumulating sorting conveyors and packing stations. |
| `showcase/airport_terminal_showcase.json` | **DES + Crowd · V&V Mature** | Multi-story international airport arrivals concourse coupled via escalators and `transfer_station` baggage carousels. |
| `showcase/tri_paradigm_compartment_fire.scenespec.json` | **3D Fire CFD · Experimental Preview** | Preliminary tri-paradigm coupling demo (DES baggage + crowd evacuation + buoyant smoke preview on CPU). Not cleared for life-safety or regulatory decisions. |
