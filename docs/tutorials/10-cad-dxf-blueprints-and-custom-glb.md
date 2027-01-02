# Tutorial 10: 2D CAD (`.dxf`), Calibrated Blueprints & Custom `.glb` Assets

<span class="hermes-badge hermes-badge--mature">CAD Import · Blueprints · Custom 3D Assets</span>
<span class="hermes-badge hermes-badge--community">Estimated Time: ~25 min</span>

Real factory and terminal layouts rarely start from a blank grid — they start from an architect's `.dxf` floorplan, a raster blueprint image, and 3D `.glb` equipment models exported from CAD or Blender. In this tutorial you will import a millimeter-unit `.dxf` floorplan into native simulation geometry, attach and 2-point-calibrate a blueprint underlay with precision grid snapping, assign custom `.glb` meshes to both a stationary machine and GPU-instanced products, inspect live 3D motion & Andon beacons, and package everything into a portable `.hermes` bundle.

## What You Will Learn

- **CAD-to-Simulation Workflow:** Parsing native ASCII `.dxf` entities (`LINE`, `LWPOLYLINE`, `ARC`, and `BLOCK`/`INSERT` pillars), automatic `$INSUNITS` millimeter-to-meter scaling, layer-to-entity mapping (`WALLS`, `ROOMS`, `DOORS`, `ZONES`), and single-step `++ctrl+z++` import undo.
- **Precision 2D Layout & Underlays:** Attaching a PNG/JPG blueprint underlay, running **2-Point Calibrate on 2D Canvas** against a known scale bar, and aligning walls and equipment with the live `(X, Y)` coordinate HUD, zoom-adaptive fine grid (`0.1 m`–`0.25 m`), and unified **`Snap (G)`** (with hold-`Alt` temporary bypass).
- **Custom `.glb` 3D Assets & Live Motion:** Binding `.glb` meshes on a `Server` and a **Product Type**, inspecting 7-state Andon beacons, speed-synced ZPA conveyor rollers, and an animated swing-arm diverter, then exporting a self-contained `.hermes` bundle that preserves every external asset.

## Downloads & Prerequisites

- **2D CAD Floorplan (`.dxf`, mm units):** [t10_factory_floorplan.dxf](../assets/tutorials/t10_factory_floorplan.dxf) *(contains `WALLS`, `ROOMS`, `DOORS`, `ZONES`, and `ANNOT_REF` layers plus a curved corner `ARC` and two `PILLAR_SQ` block `INSERT`s)*
- **Raster Blueprint with 10 m Scale Bar (`.png`):** [t10_sample_blueprint.png](../assets/tutorials/t10_sample_blueprint.png)
- **Custom 3D Equipment Mesh (`.glb`):** [t10_custom_cnc_robot.glb](../assets/tutorials/t10_custom_cnc_robot.glb)
- **Custom 3D Product Mesh (`.glb`):** [t10_custom_crate_product.glb](../assets/tutorials/t10_custom_crate_product.glb)
- **Completed Portable Bundle (`.hermes`):** [t10_cad_glb_completed.hermes](../assets/tutorials/t10_cad_glb_completed.hermes) *(also pre-installed under **Examples -> Live 3D Motion, Andon Beacons & Custom .glb Assets**)*
- **Recommended Reading:** [Workspaces & Viewports](../studio-guide/workspace-and-viewports.md) and [Project Folders & Portable Bundles](../studio-guide/project-folders-and-bundles.md)

## Production Cell & Asset Pipeline

```mermaid
flowchart LR
    DXF["t10_factory_floorplan.dxf (mm -> m)"] -->|"Layer Mapper"| LAYOUT["Walls · Walkable Hall · Doors · CAD Zones"]
    PNG["t10_sample_blueprint.png"] -->|"2-Point Scale Bar (10.0 m)"| LAYOUT
    SRC["Housing Infeed (70% Custom GLB / 30% Carton)"] --> Q["Infeed Buffer (Cap 6)"]
    Q --> CONV["ZPA Main Belt (6 m · Accumulating)"]
    CONV --> DIV["Swing-Arm QC Diverter (55% / 45%)"]
    DIV -->|"55%"| CNC["Custom GLB Robot CNC (Spindle_Jam TTF 12s / TTR 7s)"]
    DIV -->|"45%"| BENCH["Manual Inspection Bench (Weibull)"]
    CNC --> SNK["Finished Goods Out"]
    BENCH --> SNK
```

---

## Step-by-Step Instructions

=== "1. Import a Millimeter-Unit `.dxf` Floorplan"

    1. Open a fresh blank scene (**File -> New Scene**).
    2. Click **File -> Import 2D CAD / Blueprint...** and stay on the **`.dxf` Floorplan** tab.
    3. Browse to [t10_factory_floorplan.dxf](../assets/tutorials/t10_factory_floorplan.dxf). Notice HERMES automatically reads `$INSUNITS = 4` (millimeters) from the DXF header and computes a `0.001` meter scale factor, reporting a `30.0 × 18.0 m` hall footprint.
    4. Review the automatic **Layer Mapping** table:
       - `WALLS` -> **`Obstacle Wall / Barrier`** *(tessellates the `3.0 m` corner `ARC` and expands both `PILLAR_SQ` block `INSERT`s cleanly)*
       - `ROOMS` -> **`Walkable Room`**
       - `DOORS` -> **`Exit Goal / Doorway`**
       - `ZONES` -> **`CAD Zone`**
       - `ANNOT_REF` -> **`Ignore`** *(keeps drawing callouts out of physics)*
    5. Click **Import into Scene**. Switch briefly to **`3D`** to verify extruded walls, curved corner segments, and columns, then test **`++ctrl+z++`** (Undo) and **`++ctrl+shift+z++`** (Redo) — the entire multi-element CAD import behaves as one atomic undoable command.

=== "2. Attach & 2-Point Calibrate a Blueprint Image Underlay"

    When you only have a PNG or scanned facility drawing instead of vector `.dxf`, HERMES lets you calibrate it to exact real-world meters right on the 2D canvas.

    1. Open **File -> Import 2D CAD / Blueprint...** and switch to the **Blueprint Image Underlay** tab.
    2. Select [t10_sample_blueprint.png](../assets/tutorials/t10_sample_blueprint.png) and attach it to the active floor.
    3. Click **`2-Point Calibrate on 2D Canvas`**:
       - Zoom in smoothly (`++ctrl+wheel++` — up to `12×` magnification) and watch the live **`(X, Y)` Coordinate HUD** in the bottom-left corner of the 2D viewport.
       - Click the **left tick** and then the **right tick** of the red reference scale bar printed on the blueprint.
       - In the compact **Calibrate Blueprint Scale** dialog, type **`10.0`** meters and confirm.
    4. Adjust **Opacity** (`30%–50%` works well while tracing), toggle **Lock Underlay** so you do not accidentally drag it while placing equipment, and verify in **`3D`** that the calibrated floorplan aligns identically on the ground plane.
    5. Press **`++g++`** to toggle unified **Grid Snap** ON (shared across 2D and 3D): notice zoom-adaptive minor grid subdivisions (`0.25 m` / `0.1 m`) appear as you zoom in for precise station placement. Hold **`++alt++`** while dragging any station whenever you want momentary free placement without disabling snap.

=== "3. Assign Custom `.glb` Meshes & Inspect Live 3D Motion"

    Next, load the completed production cell (or open **Examples -> Live 3D Motion, Andon Beacons & Custom .glb Assets** directly) to inspect custom `.glb` asset binding and live DES animations.

    1. Download [t10_cad_glb_completed.hermes](../assets/tutorials/t10_cad_glb_completed.hermes) and import it via **File -> Import Portable Bundle (`.hermes`)...** into a clean folder *(or click **Examples -> Live 3D Motion, Andon Beacons & Custom .glb Assets** to explore the pre-installed showcase immediately)*.
    2. **Inspect the Custom Equipment `.glb`:** Select **`Custom GLB Robot CNC`** (`srv_robot_cnc`) and open the **Geometry** tab in the Inspector:
       - Under **Custom 3D Mesh**, notice `assets/meshes/custom_cnc_robot.glb` is assigned. To swap in your own `.glb` file on any `Server`, `Queue`, `Source`, `Sink`, `Conveyor`, `Diverter`, `Combiner`, `Separator`, or `Transporter`, click **Browse...** and choose a `.glb` (adjusting **Mesh Rotation** if your CAD tool exports Y-up vs. Z-up).
    3. **Inspect the Custom Product `.glb`:** Switch the left dock to **Outliner**, expand **Product & Carrier Types**, and select **`Custom GLB Housing`** (`part_custom_housing`):
       - Under **3D Preview & Mesh**, `assets/meshes/custom_crate_product.glb` renders live inside the Inspector's interactive 3D preview widget.
       - Click **`Housing Infeed`** (`src_infeed`) and check **Entity Type Mix**: `70%` `part_custom_housing` (blue custom `.glb` crates) and `30%` `part_standard_carton` (amber standard cartons).
    4. Switch to **`3D`** and press **▶ Run**. Observe four live visual cues driven directly by simulation physics:
       - **ZPA Belt & Zone LEDs:** `ZPA Main Belt` (`6.0 m`, `accumulating`, `0.85 m/s`, `capacity = 8`) scrolls its belt texture in exact sync with item velocity and lights up individual accumulation zones as downstream stations fill or fail.
       - **Animated Swing-Arm Diverter:** `Swing-Arm QC Diverter` (`preset_3d = swing_arm_diverter`) sweeps its diverter blade physically toward `Custom GLB Robot CNC` (`55%`) or `Manual Inspection Bench` (`45%`) on every routed item.
       - **7-State Andon Beacons:** `Custom GLB Robot CNC` has a deterministic `Spindle_Jam` failure profile (`operating_time`, `TTF = 12 s`, `TTR = 7 s`, `preempt_resume`). Watch its Andon beacon flip from **Green (Busy)** to **Red (Failed)** every 12 seconds of operating time while upstream products accumulate smoothly along the ZPA belt, then resume seamlessly once repaired.
       - **GPU-Instanced Custom Products:** Custom `.glb` housings and standard cartons ride side by side along the conveyor and buffer with zero CPU draw-call bottleneck.

=== "4. Export a Portable `.hermes` Bundle with Bundled `.glb` Assets"

    1. Click **File -> Export Portable Bundle (`.hermes`)...** and save `my_factory_cell.hermes`.
    2. Inspect the saved archive: HERMES automatically packs `hermes.project.json`, `model.scenespec.json`, and every referenced relative `.glb` mesh (`assets/meshes/custom_cnc_robot.glb`, `assets/meshes/custom_crate_product.glb`) and blueprint image inside the single `.hermes` zip file.
    3. Any teammate opening `my_factory_cell.hermes` on Linux or Windows sees your exact calibrated blueprint, custom equipment meshes, and GPU-instanced products without broken absolute paths.

---

## Checkpoint Verification Table

| Checkpoint | Verified Expectation (`seed = 42`, `300 s` horizon) | What It Confirms |
| :--- | :--- | :--- |
| **DXF Auto-Scale (`t10_factory_floorplan.dxf`)** | `$INSUNITS = 4` (mm) -> `30.0 × 18.0 m` hall, `ARC` + `2× INSERT` pillars | Accurate CAD-to-meter ingestion & atomic `Ctrl+Z` undo |
| **Blueprint 2-Point Calibration** | Clicking red scale bar ticks + entering `10.0 m` scales 2D & 3D identically | Sub-centimeter visual underlay alignment |
| **Custom `.glb` Resolution & Validation** | `0` errors, `0` warnings; both `.glb` meshes load in 3D & Inspector preview | Portable relative-path loading (`assets/meshes/*.glb`) |
| **Live Motion & Failure Accumulation** | **`139` finished** (`102` custom `.glb` housings + `37` cartons); `srv_robot_cnc` **`56.2%` working / `32.7%` failed** (`88.9%` bottleneck score); `conv_zpa` holds `7.9` mean accumulating items | Physics-driven Andon beacons, ZPA accumulation, and swing-arm animation |

!!! tip "Explore Zero-Code Multi-Product Routing Next"
    Ready to build a re-entrant multi-product job shop with **zero scripts**? Open **Examples -> Zero-Code Multi-Product Job Shop (Routing Sequences)** directly in HERMES Studio to inspect weighted `entity_type_mix`, top-level `routing_sequences` (`by_sequence` on Diverters and Servers), Weibull/LogNormal/Gamma service distributions, an upgraded `0.8×` speed CNC, and per-sink / per-type exit KPIs.

## Challenges to Try Next

1. **Trace a Conveyor Cell Over Your Imported `.dxf`:** After importing `t10_factory_floorplan.dxf`, enable **`Snap (G)`**, drag a `Source -> Conveyor -> Diverter -> 2× Server -> Sink` cell cleanly inside the imported walls, and use marquee box-select + `++ctrl+c++` / `++ctrl+v++` to duplicate the entire cell in one step.
2. **Swap a Different `.glb` Rotation:** Select `Custom GLB Robot CNC` -> **Geometry -> Mesh Rotation**, rotate the robot `90°` around Z to face the incoming conveyor, and confirm the transform persists cleanly when re-exported to `.hermes`.
