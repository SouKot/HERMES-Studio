# Coupling Julia into Godot 4: Architecture and Lessons from Shipping a Standalone 3D Simulation Studio

*Published: December 23, 2026 | Reading time: ~8 minutes*

Industrial simulation software rarely gets the best of both worlds. Scientific and operations research libraries written in compiled languages give you massive throughput, but usually stop at scripts and static plots. At the other extreme, visual 2D/3D simulation packages give you interactive layouts and smooth animations, yet often lock engineers into proprietary UIs or single-threaded engines when experiments scale up.

When building **HERMES Studio**, we wanted both: a fast, multi-threaded Julia simulation core driving an interactive 2D/3D authoring and visualization desktop app in **Godot 4**, shipped as a self-contained Linux and Windows download that runs without installing Julia or Godot first.

For discrete-event core throughput, our open-source [`SimDES.jl`](https://github.com/SouKot/SimDES.jl) engine processes a 2-million-event $M/M/1$ queue in `0.145 s` (`13.79M` events/sec with `3.47 MiB` of heap allocations), compared to `4.256 s` in Python `SimPy` on the same benchmark (full scripts and numbers in [Reproducible Benchmarks](../benchmarks/index.md)). Wrapping a compiled runtime like that inside a game engine UI raised three interesting systems questions:

1. Should Julia live in-process via FFI (`libjulia`) or out-of-process over local IPC?
2. How do you keep a 3D viewport smooth at 60 FPS when a simulator steps at 100x real-time?
3. How do you ship ahead-of-time compiled desktop binaries across Linux and Windows while still letting users write and hot-swap live Julia scripts?

Here is the architecture we landed on, what worked well, and where our honest bottlenecks still sit today.

---

## 1. Why Out-of-Process IPC Beat Embedding `libjulia`

Our first architectural decision was separating the Godot 4 desktop application and the Julia simulation engine into two OS processes communicating over a **localhost WebSocket carrying binary MessagePack payloads**, rather than embedding `libjulia` directly inside a GDExtension shared library.

```mermaid
flowchart LR
    subgraph Godot["Godot 4 Desktop UI Process"]
        direction TB
        V2D["2D Flow Canvas & Inspector"]
        V3D["3D Viewport (MultiMeshInstance3D)"]
        SP["Live Telemetry & SimPlot Charts"]
        IDE["Script Studio & Error Diagnostics"]
    end

    subgraph IPC["Localhost IPC Boundary"]
        WS["WebSocket + Binary MessagePack (~30 Hz throttled snapshots)"]
    end

    subgraph Julia["Compiled Julia Engine Process"]
        direction TB
        DES["SimDES (Serial & Conservative PDES)"]
        ABM["Crowd Dynamics Solver"]
        CFD["Experimental 3D Fire/Smoke Solver"]
        REPL["Multi-Seed Replication Runner"]
        HOOK["AST-Checked User Hook Module"]
    end

    V2D <-- "Scene Updates & Commands" --> WS
    IDE -- "Hook Edits (Hot-Reload)" --> WS
    WS -- "Binary Snapshots" --> V3D
    WS -- "Metrics & KPIs" --> SP
    WS <-- "Runtime Control & Telemetry" --> DES
    DES <--> ABM
    DES <--> CFD
    DES --> HOOK
```

Embedding `libjulia` in-process avoids serialization overhead, so why pay the cost of a local socket boundary? Four practical realities pushed us toward IPC:

1. **Garbage collector and threading isolation:** Julia relies on multi-threaded workers (conservative parallel discrete-event simulation, parallel multi-seed statistical replications, and vectorized solvers) and runs its own stop-the-world GC safepoints. Running that inside the same process as Godot's render loop introduces delicate C-ABI thread registration constraints and GC pause jitter directly onto UI frame pacing. Out-of-process, Julia's thread scheduler and garbage collector never contend with Godot's frame timer.
2. **Crash and fault containment:** Simulation users edit models rapidly, inspect intermediate runs, and write custom routing scripts at runtime. If a user-defined hook throws an unexpected exception, triggers excessive memory churn, or blows up a numerical step, the simulation worker catches the fault (or in the worst case restarts cleanly) while the Godot authoring UI stays alive with all layout edits intact.
3. **Independent execution cadence:** A desktop user expects 60 FPS panning, zooming, chart inspection, and parameter editing even when a simulation is advancing at 100x speed or crunching through a heavy step. Separating processes guarantees the UI stays interactive while the backend executes under lock on background worker threads.
4. **Clean compute-backend separation:** Isolating solver execution behind a local IPC contract keeps the standalone Community Beta simple and CPU-only across arbitrary Linux and Windows laptops, while making it clean to dispatch continuous solvers to dedicated GPU worker processes in a future commercial Pro tier without rewriting the Godot frontend.

---

## 2. Keeping 60 FPS When the Simulator Runs at 100x Speed

The classic trap when coupling a discrete-event engine to a 3D renderer is lockstep synchronization: advancing one event, rendering one frame, and letting the UI dictate simulator speed. As soon as you press fast-forward, event throughput collapses or the UI freezes.

### Decoupled simulation slices and ~30 Hz snapshot throttling

On the Julia side, the runner loop advances simulation time in discrete slices scaled by the user's speed multiplier (`base_dt * speed_factor`). Instead of pushing a WebSocket packet on every simulation event, snapshot emission is wall-clock throttled to roughly `30 Hz` (`0.033 s`) or bounded batch intervals. When the user turns the speed slider up to 50x or 100x, Julia processes far more simulated seconds per snapshot rather than flooding the IPC pipe with intermediate frames nobody could see.

### Client-side stale-frame coalescing

Even at 30 Hz, brief CPU spikes on either side can cause two or three snapshot packets to queue up in Godot's socket buffer. Rather than processing every queued frame sequentially (which creates sluggish visual catch-up lag), Godot drains the socket each `_process` tick, flushes control/error events in order, and **keeps only the newest snapshot**:

```gdscript
func _drain_socket_packets() -> void:
    var latest_snapshot: Dictionary = {}
    while socket.get_available_packet_count() > 0:
        var packet := socket.get_packet()
        var msg := codec.decode_and_validate(packet)
        if msg.is_empty():
            continue
        if msg.get("kind", "") == "snapshot":
            latest_snapshot = msg  # Coalesce older visual states in queue
        else:
            if not latest_snapshot.is_empty():
                message_received.emit(latest_snapshot)
                latest_snapshot = {}
            message_received.emit(msg)
    if not latest_snapshot.is_empty():
        message_received.emit(latest_snapshot)
```

If an error or lifecycle state change arrives after a queued snapshot, the pending snapshot flushes right before the state event so UI transitions stay strictly ordered while obsolete intermediate frames are skipped for free.

### GPU instancing with `MultiMeshInstance3D`

Even after snapshots reach Godot cleanly, creating and destroying `Node3D` scene nodes for moving pallets, boxes, operators, AGVs, and forklifts quickly overwhelms Godot's scene tree.

Instead, every dynamic entity class renders through dedicated **`MultiMeshInstance3D`** pools (separate instanced batches for boxes, slatted pallets, totes, cylinders, packed sub-items, mobile operators, AGVs, forklifts, tuggers, and pedestrians). Each snapshot updates target `Transform3D` matrices and status colors in memory, and Godot's `_process(delta)` applies smooth client-side `lerp`/`slerp` interpolation between the 30 Hz backend ticks. GPU draw calls remain nearly constant from 5 AGVs up through low hundreds of vehicles and active loads.

### Bypassing 3D entirely for statistical experiments

Live 3D is great for visual debugging and stakeholder walkthroughs, but serious industrial engineering requires multi-seed statistics. When running Monte Carlo replications (for example, 20 to 50 seeds across multi-hour horizons to compute 95% Student-$t$ confidence intervals), the **Multi-Seed Replication Runner** executes across Julia CPU threads in memory with zero 3D snapshot marshaling overhead.

---

## 3. Packaging Standalone Linux & Windows Binaries (With Live User Scripting)

Asking an industrial engineer or operations researcher to install matching versions of Julia, Godot, C++ extensions, and 30 package dependencies before opening their first factory model kills adoption immediately. Our distribution target was straightforward: download an archive on Linux or Windows, double-click one executable, and start modeling offline with zero telemetry.

Building that experience surfaced three engineering challenges:

1. **Eliminating Time-to-First-X (TTFX):** Fresh Julia processes traditionally spend several seconds JIT-compiling plotting, network, and simulation code the first time a button is clicked. By compiling an ahead-of-time system image warmed with representative discrete-event, routing, crowd, and protocol workloads, the desktop backend launches and responds almost immediately on first model run.
2. **Supporting live Julia scripting inside a compiled app:** Precompilation solves startup latency, yet it introduces a contradiction: simulation practitioners constantly need custom dispatching rules, arrival schedules, equipment lifecycle hooks, and custom KPIs. If everything is frozen into static machine code, users lose extensibility. We addressed this by separating the ahead-of-time compiled core runtime from an isolated **user model module** validated by a static AST safety check. When a user writes a function in the built-in Script Studio and presses run (or hot-swaps mid-simulation), only those lightweight user hook functions compile cleanly against the already-loaded core API, with zero external Julia toolchain required on the user's machine.
3. **Cross-platform process supervision and display scaling:** Desktop bugs rarely appear symmetrically across operating systems. On Windows, cleanly supervising child worker processes (ensuring background Julia engines never become orphaned if the user force-closes the window), keeping native shared-library paths hermetic, and aligning canvas overlay widgets cleanly across different OS HiDPI scaling factors all required platform-specific testing beyond "it works on Linux."

---

## 4. What This Looks Like in Practice

Below are two captures straight from the standalone Godot 4 viewport driven by the compiled Julia runtime.

First, a warehouse material-handling layout combining 3D high-bay pallet racks (`bay x level x depth`), directed one-way/two-way path networks, battery-aware AGVs, and manual forklifts sharing licensed operators from a resource pool:

![Warehouse AGV, Forklift, and 3D Pallet Rack Simulation](../assets/media/05_path_aisle_reroute.gif)

Second, a multi-paradigm prototype coupling discrete-event logic with continuous 3D fire and smoke transport (a 0 to 15 s compartment fire where a virtual smoke detector trips a control PLC relay that turns on an exhaust fan):

!!! warning "Experimental Preview"
    The 3D fire and smoke CFD solver shown below (`SimFluid`) is an **Experimental Preview** under active development and validation. It must not be relied upon as the sole basis for statutory life-safety or regulatory engineering sign-off. See the [Verification, Validation & Accuracy Hub](../verification/index.md) for current validation status across every domain.

![3D Compartment Fire and Closed-Loop Smoke Control](../assets/media/06_steckler_fire_smoke_des.gif)

*(In both captures, auxiliary numerical/floor layout grids are toggled off so physical flow and geometry remain clear.)*

---

## 5. Honest Bottlenecks Today (and What Comes Next)

Every beta architecture has real performance boundaries. Being clear about where ours currently sit matters much more than hand-waving them away:

- **GDScript MessagePack map decoding at 1,000+ live 3D entities:** While Godot draws dynamic vehicles and loads via GPU-instanced `MultiMeshInstance3D` pools, AGVs, discrete loads, and rack slot states currently still travel as nested MessagePack dictionaries decoded in single-threaded GDScript every snapshot. Our pedestrian crowd engine already uses a flat packed `Float32` binary array fast path, whereas logistics vehicles and items do not yet. That makes **dozens to low hundreds** of active AGVs and racks feel smooth in live 3D today, while pushing simultaneously into **thousands** of live tracked 3D pallets/vehicles hits single-threaded GDScript decoding overhead well before Julia or your GPU saturates. Moving AGV, item, and rack transforms onto that same packed binary buffer path is high on our follow-up list.
- **Per-slot 3D rack heatmap updates:** Static 3D rack frames are built once on layout change, so dozens of racks with live heatmaps turned off are lightweight. However, toggling live 3D rack heatmaps (`occupancy`, `dwell`, or `sku` coloring) on across many huge racks currently updates individual slot cell materials on the CPU per snapshot. Converting rack heatmap overlays into a `MultiMeshInstance3D` layer will eliminate that CPU bottleneck.
- **CPU Community Beta vs. GPU-ready continuous solvers:** Standalone Community Beta builds ship CPU-only solvers so any Windows or Linux user can extract and run the archive without CUDA/driver mismatches. The continuous crowd and 3D fluid solvers are already structured for GPU acceleration, which we plan to package for a future commercial **Pro** edition alongside commercial support.

---

If you want to inspect the architecture or try the standalone Linux and Windows binaries yourself:

- **Desktop App (Community Beta, free offline for learning, academic teaching/non-commercial research, and evaluation; MIT docs & example models):** [`SouKot/HERMES-Studio`](https://github.com/SouKot/HERMES-Studio) and [Quickstart & Installation](../getting-started/installation.md)
- **Open-Core Simulation Packages (AGPLv3, registered in Julia General):** [`SimCore.jl`](https://github.com/SouKot/SimCore.jl) and [`SimDES.jl`](https://github.com/SouKot/SimDES.jl) (commercial OEM dual-licensing available separately)
