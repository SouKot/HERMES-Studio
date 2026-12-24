# Engineering Blog

Technical architecture notes, performance deep dives, and engineering lessons from building **HERMES Studio** (a standalone 2D/3D simulation desktop application coupling compiled Julia with Godot 4) alongside its open-core **AGPLv3** Julia packages ([`SimCore.jl`](https://github.com/SouKot/SimCore.jl) and [`SimDES.jl`](https://github.com/SouKot/SimDES.jl)).

---

## Articles

### [Coupling Julia into Godot 4: Architecture and Lessons from Shipping a Standalone 3D Simulation Studio](coupling-julia-into-godot-4.md)
*Published: December 23, 2026 | ~10 min read*

Why we chose out-of-process binary WebSocket IPC over embedding `libjulia` in-process, how client-side snapshot coalescing and `MultiMeshInstance3D` instancing keep the viewport smooth while the simulation accelerates, how Julia's compilation ladder compares to Python and C++/Rust for desktop distribution and IP protection, and acknowledgments of the open-source stacks behind HERMES Studio.

---

## Planned Engineering Topics

- **Automatic Graph Partitioning for Conservative Parallel DES:** Explaining lookahead, `Union-Find` submodel contraction, signal/resource boundaries, and deterministic parity in [`SimDES.jl`](https://github.com/SouKot/SimDES.jl).
- **Synchronizing Three Simulation Paradigms on One Clock:** Coordinating event-driven `SimDES` logistics with fixed-step pedestrian crowds and experimental 3D smoke/fire transport.
- **Why Utilization % Lies in Factory Simulation:** Real-time 7-state equipment telemetry and active-period bottleneck detection inside an event-driven core.
