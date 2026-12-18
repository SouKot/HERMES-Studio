# Flow Graphs, Subgraphs & Control Networks

While the **2D** and **3D** views focus on physical plant geometry, **Flow** view and subgraph tools define **routing logic, typed boundaries, hierarchical workcells, and closed-loop PLC interlocks**.

## 1. Visual Connections & Multi-Wire Port Channels

Connecting components on the 2D canvas or Flow graph creates typed routing links:

- **Connection Inspector Fields:** Select any wire to configure transit **`latency`** (s), branching **`routing_weights`** / probabilities, and conditional **Flow Guards**.
- **Multi-Wire Port Channels:** When parallel conveyors, lanes, or signals converge on a single node, click the channel indicator popup (`authoring_channel_popup.gd` / `authoring_wire_popup.gd`) to inspect, reorder slot priorities, or disconnect individual wires without tangling your floorplan.
- **Routing Styles:** Switch edges cleanly between curved splines and orthogonal CAD routing from the bottom-center canvas overlay toolbar.

## 2. The Flow Graph Editor (`Flow` View)

Switch to **`Flow`** in the top view bar to design pedestrian or hybrid state-machine workflows explicitly:

- **Flow Scopes & Nodes:** Place Flow Nodes (process stages, delays, splits, decision forks) inside **Flow Scopes** (domain isolation boundaries matching `IRFlowScope`).
- **Guards & Actions:** Attach boolean guard expressions (for example, queue occupancy thresholds or entity attributes) or `HermesAPI` action snippets to transitions cleanly separated from 2D/3D spatial transforms.

## 3. Grouping, Subgraphs & Reusable Templates

Large plants stay readable when repeated cells are encapsulated:

1. Select two or more connected elements in **2D** and press **`++ctrl+g++`** (or click **Group**).
2. Right-click or click **Template** on the canvas overlay toolbar to save the group as a reusable catalog entry inside **Templates & Subgraphs**.
3. **Subgraph Boundary Ports & Overrides:** Expose internal input, output, or signal ports onto the subgraph perimeter and adjust per-instance parameter overrides (capacities, service means) without duplicating code.
4. Press **`++ctrl+shift+g++`** (**Ungroup**) whenever you want to expand a composite subsystem back into top-level elements cleanly (`subgraph flattening`).

## 4. Declarative `ControlNetwork` & PLC Interlocks

Avoid hardcoding brittle element IDs inside scripts when wiring physical automation or life-safety interlocks:

- Place a **`Controller PLC / Interlock`** (`controller_plc`) block and wire signal inputs from queues, conveyors, or detectors (`virtual_detector`).
- Connect signal outputs from the PLC to downstream actuators such as **`Hybrid Doorway / Gate`** (`hybrid_gate`, dynamic unlatching on fire alarm or throughput trigger) or **`Boundary Vent / Louver`** (`fluid_vent`).
- All interlock links validate automatically in **Live Diagnostics** before simulation begins.

Next: visualize live metrics and export telemetry in [Charts & Live Telemetry](charts-and-live-telemetry.md).
