# Workspaces, Viewports & Spatial Levels

HERMES Studio separates spatial modeling (**2D** and **3D**), process connectivity (**Flow**), and hierarchy navigation (**Outliner**) into synchronized views sharing one live `.scenespec` document.

## 1. The 2D CAD Canvas (`2D` View)

Use **2D** for rapid plant layout, walkable concourse drawing, and wiring component flows:

- **Navigation, Zoom-Adaptive Grid & Live Coordinate HUD:** Pan by middle-drag (or right-drag), zoom smoothly around the cursor with the scroll wheel (up to **`12×`** for crisp `0.10 m` architectural tracing, even when hovering over blocks), or click **Frame All** on the bottom-center canvas overlay toolbar to fit the entire scene. A top-right **Coordinate HUD** displays live cursor world coordinates `(X, Y)` in meters plus active resize/draw dimensions (`Size: W × H`).
- **Unified Optional Grid Snap (`Snap (G)`):** Toggle **`Snap: ON/OFF`** (`++g++`) and pick a grid increment (`0.10 m`, `0.25 m`, `0.50 m`, `1.00 m`, `2.00 m`) from the canvas overlay toolbar. Grid snapping applies uniformly across block creation, dragging, corner resizing, CAD zones, walkable polygons, path nodes, conveyors, unlocked blueprint dragging, and the 3D gizmo; hold **`++alt++`** during any drag to bypass snap temporarily.
- **2D Marquee Box-Selection & Global Clipboard (`++ctrl+c++` / `++ctrl+x++` / `++ctrl+v++`):** Click-and-drag on empty canvas (or inside a `walkable_room` without moving the floorplate) to marquee-select multiple blocks (`Shift+Drag` to add). Use **Cut (`++ctrl+x++`)**, **Copy (`++ctrl+c++`)**, **Paste (`++ctrl+v++`)** (preserving internal connections), **Duplicate (`++ctrl+d++`)**, **Select All (`++ctrl+a++`)**, and **Edit** menu actions across 2D, 3D, and Flow views.
- **Overlay Toolbar (2D Mode):**
  - **Group (`++ctrl+g++`) / Ungroup (`++ctrl+shift+g++`):** Bundle selected elements into a reusable subsystem or unpack them.
  - **Template:** Package selected elements into a reusable catalog template stored inside the scene.
  - **CAD Zone:** Draw, move, resize, rename, and manage visual 2D layout zones on the floorplan. Double-click or use the **CAD Zones** panel to add or clean up department boundaries.
  - **Interactive 2D Labels & Live Stat Pills (`Labels` / `++l++` & `Aa`):** Click **`Labels (L)`** (or press **`++l++`**) to cycle canvas label visibility across **`All`**, **`Compact`**, **`Focus`** (hides unselected names and stat pills when paired with `Match Names (Auto)` so hovered labels stay unobstructed), and **`Off`**. Drag any label handle directly on the canvas to reposition it, or open the **`Aa`** (**2D Labels & Stats**) popover to switch between **Fixed Screen Size (Separates on Zoom)** (default) and **Scale With Canvas**, toggle **Auto-Declutter Overlaps** (selected and hovered stations always stay on top), customize independent **Name Size** (`8–24 px`), **Stat Size** (`8–20 px`), font family/weight, **`Theme Default (Auto)`** or custom colors, and toggle **Show Mini Fill / Utilization Bar**.
  - **Batch Visual Styling & Format Painter:** Multi-select elements in 2D or 3D to edit shared colors, 2D/3D geometry presets, and visibility at once in the Inspector (single-step Undo), or right-click any element to **Copy Visual Style** and **Paste Visual Style** onto other stations across either viewport.
  - **Edit Polygon:** Inspect and edit vertex coordinates of a selected `walkable_room` polygon directly on the floorplan.
  - **5-Mode Path Network Editor:** When a `path_network` is active, use the top toolbar (`1` Select, `2` Add Node, `3` Connect `1-Way`, `4` Connect `2-Way`, `5` Chain Nodes) to snap nodes onto entity access faces, block or unblock nodes live, and verify connectivity.
  - **Auto-Layout & Wire Styles:** Arrange schematic nodes horizontally, inspect proactive port-compatibility highlights while dragging wires, and switch wire shapes between curved and orthogonal routing.
  - **Floor Filter (`All Floors` / Floor `N`):** Isolate geometry on a single elevation when authoring multi-story terminals or buildings.
- **Full Undo / Redo (`++ctrl+z++` / `++ctrl+y++` or `++ctrl+shift+z++`):** Drag moves (coalesced atomically), connections, port edits, copy/paste batches, CAD imports, label positions, and Inspector changes support single-step undo and redo with live action tooltips on the toolbar buttons.

![Interactive 2D Labels & CAD Zones](../assets/studio-guide/08_labels_and_cad_zones_2d.png)

*Annotated 2D layout showing `Labels (L)` + `Aa` typography controls, draggable MSDF canvas labels, CAD layout zones, and the Geometry label-style overrides.*

![5-Mode Path Network Editor & Connectivity Matrix](../assets/studio-guide/10_path_editor_docking_matrix.png)

*Active Path Edit mode displaying the floating `1–5` guidepath toolbar, access-face dock handles (`agv_q_dock`, `agv_rack_dock`), and Inspector **Connectivity Matrix**.*

## 2. The 3D Interactive Viewport (`3D` View)

Switch to **3D** before or during a simulation run to inspect 3D machinery meshes, conveyor item accumulation, human-scale walking pedestrians, and multi-floor elevations:

![3D Multi-Level Airport Terminal & Outliner](../assets/studio-guide/03_viewports_3d_airport.png)

*Live two-level airport co-simulation in `3D` view paired with the multi-floor hierarchy **Outliner** and `SimCrowd` + `SimDES` status telemetry.*

- **Camera Controls:** Orbit, pan, zoom, and press **`++f++`** to focus the camera cleanly on the selected element.
- **3D Direct Manipulation Gizmos:** Select any element in 3D to manipulate position, heading, and footprint interactively:
  - **`++w++`:** Translate mode (move along `X`/`Y`/`Z` axes)
  - **`++e++`:** Rotate mode (yaw heading)
  - **`++r++`:** Resize mode (footprint length/width/scale)
  - **`++g++`:** Toggle unified 2D/3D **Grid Snap** (`ON`/`OFF`)
  - **`++escape++`:** Cancel active gizmo drag or clear gizmo focus
- **Live 3D Floor Heatmaps, Collective Crowd Color Lenses & Individual Agent Tracing:**
  - **3D Floor Heatmap Overlay (`Heatmap` dropdown):** Switch on-demand between **`Off`** (zero runtime overhead), **`Fruin LOS`** (`A`–`F` pedestrian density brackets with floating legend), **`Density`** (EMA-smoothed $\text{ped/m}^2$), and **`Footfall`** (cumulative pedestrian traffic).
  - **Collective Crowd Color Lens (`Crowd` dropdown):** Color all active pedestrians simultaneously in both 2D and 3D by **`Profile`** (default), **`Speed`**, **`State`** (`walking`, `queuing`, `waiting`, `in_service`), or local **`Fruin LOS`**.
  - **Individual 2D & 3D Pedestrian Picking & Trace Debugging:** Click any pedestrian directly in **3D** or **2D** (while running or paused) to inspect live speed, state, and itinerary target, pin a custom **Trace Color** (6 quick swatches or color picker that supersedes collective lenses), toggle a color-matched **2D & 3D Breadcrumb Trail**, or toggle **Follow in 3D Camera**.
- **Overlay Toolbar (3D Mode):** Toggle 3D directional flow arrows and adjust arrow scale alongside the Floor Filter, Wall Cutaway, Crowd Color Lens, and Floor Heatmap controls.

## 3. Multi-Level Spatial Floor Manager

Multi-story buildings (such as airports, warehouses with mezzanines, or multi-floor egress models) are configured in **Scene Properties -> Spatial Levels & Bounds** (visible whenever empty canvas is selected):

1. Click **`+ Add Floor Level`** to define a new level (`id`, human-readable `Name`, base elevation **`Elev Z`**, ceiling **`Height`**, and **`Vis`** visibility toggle).
2. Assign components to a floor in their **Geometry** inspector tab, or filter both 2D and 3D viewports via the **Floor Filter** dropdown.
3. **`Shift elements when level elevation changes`:** Keep this enabled when raising or lowering an entire floor (`Elev Z`) so every element assigned to that floor preserves its relative height above the slab automatically; disable it only when shifting a level datum independently.

## 4. Catalog, Outliner & Undockable Windows

- **Catalog | Outliner Switcher (Left Dock):** Click **Catalog** to instantiate new components, or **Outliner** to search and jump across hierarchical elements, subgraphs, the **Product & Carrier Types** blueprint section (**`+ Type`**), and live running items nested under their current station (click any live item to inspect or recolor it for visual trace debugging).
- **Inspector Undocking (`Undock`):** Click **Undock** at the top-right of **Scene Properties / Inspector** to pop the entire tabbed Inspector out into an independent OS window (`OSWindowHost`) on a second monitor.
- **Floating Studio Tools:** **Charts**, **Console**, **Scripts**, **Verification Dossier Builder**, and **Live Variables** open in resizable native OS windows so charts and Julia code never obscure your 3D viewport.

Next: inspect every built-in building block in [Catalog & Components](catalog-and-components.md).
