# Coupling Julia into Godot 4: Architecture and Lessons from Shipping a Standalone 3D Simulation Studio

*Published: December 23, 2026 | Reading time: ~12 minutes*

Industrial simulation software rarely gets the best of both worlds. Scientific and operations research libraries written in compiled languages give you massive throughput, but usually stop at scripts and static plots. At the other extreme, visual 2D/3D simulation packages give you interactive layouts and smooth animations, yet often lock engineers into proprietary UIs or single-threaded engines when experiments scale up.

When building **HERMES Studio**, we (full disclosure: "we" means one human engineer and an AI coding assistant who writes boilerplate at superhuman speed and occasionally invents creative bugs at the exact same speed) wanted both: a fast, multi-threaded Julia simulation core driving an interactive 2D/3D authoring and visualization desktop app in **Godot 4**, shipped as a self-contained Linux and Windows download that runs without installing Julia or Godot first.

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
        HOOK["Isolated User Hook Module"]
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

Embedding `libjulia` in-process avoids serialization overhead, so why pay the cost of a local socket boundary? Four practical systems realities pushed us toward IPC:

1. **Runtime, signal-handler, and shared-library isolation:** Embedding `libjulia` inside a C++ game engine means sharing one process address space across Godot, C++ GDExtensions, and Julia's bundled LLVM, OpenBLAS, OpenMP, and `libstdc++` stack. In practice, that brings thorny cross-platform hazards: OS signal-handler collisions (`SIGSEGV` and GC safepoint signals vs. host crash handlers), foreign-thread adoption rules (`jl_adopt_thread`) across engine threads, symbol/DLL version conflicts on Linux and Windows, and the fact that `jl_init()` cannot be cleanly torn down and re-initialized inside the same process. Two OS processes erase that entire class of integration bugs.
2. **Real fault and OOM containment (beyond exceptions):** Normal Julia exceptions in a user script are easy to catch in-process with `try`/`catch`. What you cannot cleanly survive in-process are runaway infinite loops in a custom hook, out-of-memory kills, wedged worker threads, or native segfaults inside C/FFT/GPU libraries. Out-of-process, a crashed or runaway simulation worker can be terminated and respawned cleanly while the Godot authoring UI stays up with all unsaved layout edits intact.
3. **Localhost today, remote server tomorrow (plus painless upgrades):** A WebSocket boundary avoids maintaining a brittle `godot-cpp` to `libjulia` C-ABI shim across every Julia and Godot 4 minor release, lets us test and restart the Julia backend independently of the GUI, and leaves the door open for a lightweight laptop frontend to drive a headless multi-core or GPU Linux server later with minimal frontend changes.
4. **Clean compute-backend separation:** Isolating solver execution behind a local IPC contract keeps the standalone Community Beta simple and CPU-only across arbitrary Linux and Windows laptops, while making it clean to dispatch continuous solvers to dedicated GPU worker processes in a future commercial Pro tier without rewriting the Godot frontend.

Why localhost WebSockets + MessagePack instead of POSIX/Windows shared memory (`mmap`)? WebSockets gave us straightforward cross-platform framing on Linux and Windows, trivial debugging, and a free path to remote servers, at the cost of serialization and copy overhead once you stream thousands of live 3D entities per frame (a trade-off we revisit honestly in Section 5).

---

## 2. Decoupling Viewport Frame Rate from Simulation Speed

The classic trap when coupling a discrete-event engine to a 3D renderer is lockstep synchronization: advancing one event, rendering one frame, and letting the UI dictate simulator speed. As soon as you press fast-forward, event throughput collapses or the UI freezes.

### Decoupled simulation slices, ~30 Hz cadence, and exact KPIs

On the Julia side, the runner loop advances simulation time in slices scaled by the user's speed multiplier (`base_dt * speed_factor`) and targets roughly a `30 Hz` (`0.033 s`) wall-clock snapshot cadence (with bounded event batches for responsiveness during long slices). Turning the speed slider up to 50x or 100x lets Julia advance far more simulated seconds per visual snapshot rather than pushing every discrete event over the socket.

One natural question here is whether throttling or dropping visual snapshots corrupts live charts and equipment metrics. It does not: all operational statistics (time-weighted queue lengths, utilization, 7-state breakdowns, and bottleneck scores) are accumulated exact-per-event inside Julia. Throttled snapshots only reduce live visual sampling density, never the numerical accuracy of the underlying KPIs.

### Client-side stale-frame coalescing

During dense event bursts or brief CPU spikes on either side, several snapshot packets can pile up in Godot's socket buffer. Rather than applying every queued frame sequentially (which creates sluggish visual catch-up lag), Godot drains the socket each `_process` tick, flushes control and error events in order, and **keeps only the newest snapshot**:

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

If an error or lifecycle state change arrives after a queued snapshot, the pending snapshot flushes right before the state event so UI transitions stay strictly ordered while redundant scene and chart updates are skipped. Notice one honest catch in that snippet: because message framing currently puts `kind` inside the MessagePack payload, Godot still decodes queued packets before discarding older snapshots. Prefixing each binary frame with a 1-byte packet-type tag so stale snapshot bytes can be dropped *before* MessagePack decoding is a straightforward next optimization.

### GPU instancing with `MultiMeshInstance3D`

Even after snapshots reach Godot cleanly, creating and destroying `Node3D` scene nodes for moving pallets, boxes, operators, AGVs, and forklifts quickly overwhelms Godot's scene tree.

Instead, every dynamic entity class renders through dedicated **`MultiMeshInstance3D`** pools (separate instanced batches for boxes, slatted pallets, totes, cylinders, packed sub-items, mobile operators, AGVs, forklifts, tuggers, and pedestrians). Each snapshot updates target `Transform3D` matrices and status colors in memory, and Godot's `_process(delta)` applies smooth client-side `lerp`/`slerp` interpolation between snapshots. GPU draw calls remain nearly constant from 5 AGVs up through low hundreds of vehicles and active loads. At interactive observation speeds (roughly 1x to 10x), interpolation makes vehicle and load motion smooth; at 50x to 100x fast-forward, where several simulated seconds elapse per visual tick, the 3D viewport acts as a live flow-activity overview while Julia's discrete-event engine remains authoritative.

### Bypassing 3D entirely for statistical experiments

Live 3D is great for visual debugging and stakeholder walkthroughs, but serious industrial engineering requires multi-seed statistics. When running Monte Carlo replications (for example, 20 to 50 seeds across multi-hour horizons to compute 95% Student-$t$ confidence intervals), the **Multi-Seed Replication Runner** executes across Julia CPU threads in memory with zero 3D snapshot marshaling overhead.

---

## 3. Packaging Standalone Linux & Windows Binaries (With Live User Scripting)

Asking an industrial engineer or operations researcher to install matching versions of Julia, Godot, C++ extensions, and 30 package dependencies before opening their first factory model kills adoption immediately. Our distribution target was straightforward: download an archive on Linux or Windows, double-click one executable, and start modeling offline with zero telemetry.

### Standing on Julia's Compilation Evolution

Shipping a desktop application like this today owes a huge amount to years of sustained work by the JuliaLang core team and package ecosystem. Not long ago, "compiling Julia for end-user distribution" effectively meant tolerating multi-second Time-to-First-Plot delays every time a fresh session started. Over recent Julia releases, the community built a practical compilation ladder where each step trades extra engineering discipline for faster startup and smaller deliverables:

| Compilation Stage | Core Tooling | Best Fit | Extra Engineering Effort Required |
| :--- | :--- | :--- | :--- |
| **Stage 1: Package Precompilation** | `PrecompileTools.jl`, Julia 1.9+ native pkgimages | Open-source libraries (`SimCore.jl`, `SimDES.jl`) | Minimal code changes; drastically cuts interactive latency in a normal Julia session, though it still expects a local Julia install and leaves noticeable cold-start overhead for a standalone GUI. |
| **Stage 2: Relocatable System Images** | `PackageCompiler.jl` | Full desktop authoring apps that still need live user scripting | Eliminates first-run JIT pauses across core workflows while keeping the dynamic runtime alive. Requires curating representative warm-up workloads so real UI paths stay precompiled, keeping native shared libraries relocatable across Linux and Windows, and accepting larger archives (roughly 275 to 300 MB compressed for our full Godot + Julia + charting desktop bundles). |
| **Stage 3: Trimmed Standalone Executables** | `juliac` and Julia 1.12+ trimming | Focused compute workers and native CLI solvers | Unlocks dramatically smaller binaries and rapid cold starts by stripping unused runtime and IR metadata. Still young compared to decades-old C++/Rust toolchains (and not every ecosystem package is trim-clean yet); demands strict end-to-end type stability, eliminating accidental dynamic dispatch, avoiding runtime `eval` or reflection on compiled paths, pruning heavy transitive dependencies, and isolating live user scripting outside the trimmed binary boundary. |

In short, each rung gives you leaner, faster startup, but demands progressively stricter static typing and tighter boundary hygiene.

### Compilation and IP Protection: Julia vs. Python and C++/Rust

Builders evaluating Julia for commercial desktop software often ask how its packaging and source-protection capabilities compare to Python or systems languages like C++ and Rust:

| Dimension | Python | Julia (Today) | C++ / Rust |
| :--- | :--- | :--- | :--- |
| **Execution Speed & Cold Start** | Fast interpreter startup in directory bundles (`--onedir`), while pure-Python loops remain slow unless offloaded to C, Cython, Numba, or Rust extensions. | Near-C steady-state throughput (even under regular JIT); ahead-of-time system images and trimmed binaries bring cold-start and first-call latency down from seconds to fractions of a second. | Native execution speed and minimal cold-start latency by default. |
| **Binary Footprint & Tooling Maturity** | Mature cross-platform bundlers with moderate footprint containing an embedded interpreter. | Roughly 275 to 300 MB compressed for full desktop system-image bundles; trimmed executables cut size sharply as tooling matures across platforms. | Smallest standalone binaries and the most mature cross-platform release toolchains. |
| **Source / IP Protection & Asset Packaging** | Standard bundlers typically ship `.pyc` bytecode that is straightforward to decompile unless hot modules are compiled via Cython or Nuitka. | System images compile precompiled methods to native machine code while keeping runtime metadata; trimmed native binaries strip unused IR and compiler metadata to approach C++/Rust opacity, paired with standard engine asset packing on the Godot side. | Ahead-of-time machine code with stripped debug symbols provides the strongest practical baseline against casual source inspection. |
| **Live User Scripting Inside the App** | Trivial (same language natively), at interpreted Python speeds. | User hooks compile to native code in the exact same language as the solver core once the runtime boundary is cleanly structured. | Requires embedding a second scripting runtime (Lua, Python, or Rhai) plus an FFI binding layer. |

One practical security caveat applies across every row of that table: no client-side binary format or local asset encryption can make software mathematically immune to a determined reverse engineer with a debugger. Once code runs on a user's machine, sound engineering protection is about shipping compiled machine code without raw source or IR, using standard engine asset packaging, and backing distribution with clear licensing rather than security-by-obscurity claims.

### Solving User Extensibility and Cross-Platform Desktop Quirks

Building on top of Julia's compilation stack still left two hands-on packaging problems to solve for a smooth desktop beta:

1. **Supporting live Julia scripting inside a compiled app:** Precompilation solves startup latency, yet it introduces a contradiction: simulation practitioners constantly need custom dispatching rules, arrival schedules, equipment lifecycle hooks, and custom KPIs. If everything is frozen into static machine code, users lose extensibility. We addressed this by separating the ahead-of-time compiled core runtime from an isolated **user model module** equipped with lightweight AST guardrails to catch accidental side effects and runtime footguns (important distinction: this is a local desktop productivity guardrail for your own models, not an adversarial OS/VM security sandbox for untrusted third-party code). When a user writes a function in the built-in Script Studio and presses run (or hot-swaps mid-simulation), only those lightweight user hook functions compile cleanly against the already-loaded core API, with zero external Julia toolchain required on the user's machine.
2. **Cross-platform builds, process supervision, and display scaling:** Desktop bugs rarely appear symmetrically across operating systems. Unlike Go or Rust, Julia ahead-of-time system images and trimmed binaries currently require native builds on each target OS (building Linux on Linux and Windows on Windows, which is also why Linux and Windows shipped first ahead of macOS). On Windows in particular, supervising child worker processes cleanly (ensuring background Julia engines never become orphaned if the user force-closes the window), keeping native shared-library paths hermetic, and aligning canvas overlay widgets accurately across different OS HiDPI scaling factors all required dedicated platform testing beyond "it works on Linux."

---

## 4. What This Looks Like in Practice

Below are two captures straight from the Godot 4 desktop interface driven by the compiled Julia runtime, showing both the 2D live-control canvas and the 3D multi-physics viewport.

First, the **2D authoring and live-control canvas** running a warehouse material-handling model (high-bay pallet racks, directed one-way/two-way path networks, battery-aware AGVs, and manual forklifts sharing licensed operators from a resource pool). Blocking and unblocking a path node in Godot sends a live command over WebSocket to Julia, which dynamically reroutes active AGVs mid-run without stopping the simulation:

![2D Warehouse AGV, Forklift, and Live Path Rerouting](../assets/media/05_path_aisle_reroute.gif)

Second, the **3D viewport** running a multi-paradigm prototype that couples discrete-event logic with continuous 3D fire and smoke transport (0 to 15 s of a compartment fire where a virtual smoke detector trips a control PLC relay that turns on an exhaust fan; numerical CFD cell grids and the 3D floor alignment grid are toggled off so the flame and smoke plume stay clear):

!!! warning "Experimental Preview"
    The 3D fire and smoke CFD solver shown below (`SimFluid`) is an **Experimental Preview** under active development and validation. It must not be relied upon as the sole basis for statutory life-safety or regulatory engineering sign-off. See the [Verification, Validation & Accuracy Hub](../verification/index.md) for current validation status across every domain.

![3D Compartment Fire and Closed-Loop Smoke Control](../assets/media/06_steckler_fire_smoke_des.gif)

---

## 5. Honest Bottlenecks Today (and What Comes Next)

Every beta architecture has real performance boundaries. Being clear about where ours currently sit matters much more than hand-waving them away:

- **GDScript MessagePack map decoding at 1,000+ live 3D entities:** While Godot draws dynamic vehicles and loads via GPU-instanced `MultiMeshInstance3D` pools, AGVs, discrete loads, and rack slot states currently still travel as nested MessagePack dictionaries decoded in single-threaded GDScript every snapshot. Our pedestrian crowd engine already uses a flat packed `Float32` binary array fast path, whereas logistics vehicles and items do not yet. That makes **dozens to low hundreds** of active AGVs and racks feel smooth in live 3D today, while pushing simultaneously into **thousands** of live tracked 3D pallets/vehicles hits single-threaded GDScript decoding overhead well before Julia or your GPU saturates. Moving AGV, item, and rack transforms onto that same packed binary buffer path (and adding the 1-byte raw packet header from Section 2) is high on our follow-up list.
- **Per-slot 3D rack heatmap updates:** Static 3D rack frames are built once on layout change, so dozens of racks with live heatmaps turned off are lightweight. However, toggling live 3D rack heatmaps (`occupancy`, `dwell`, or `sku` coloring) on across many huge racks currently updates individual slot cell materials on the CPU per snapshot. Converting rack heatmap overlays into a `MultiMeshInstance3D` layer will eliminate that CPU bottleneck.
- **Snapshot serialization under the step lock:** On the Julia side, building a live snapshot currently holds the simulation step lock while serializing entity state. Separating lightweight state capture under lock from MessagePack encoding and socket transmission outside the lock is the backend half of reducing frame jitter on very large models.
- **Cross-platform GPU runtime packaging:** Shipping universal GPU runtimes inside a zero-setup desktop archive across arbitrary NVIDIA, AMD, and Intel driver stacks is a substantial packaging and support surface. Our continuous crowd and 3D fluid solvers are written with `KernelAbstractions.jl` for GPU execution (benchmarked on CUDA), while the free Community Beta ships portable CPU-only binaries and reserves GPU-accelerated builds and commercial support for a future **Pro** edition.

---

## 6. Standing on Open-Source Shoulders

A "team" of one human, some caffeine, and an AI coding assistant has no business building a simulation studio that combines discrete events, crowds, fluid dynamics, live scripting, and interactive 3D graphics from scratch. The only reason it is even remotely possible (and verifiable against published queueing and pedestrian benchmarks) is the foundational work across several open-source ecosystems:

- **JuliaLang & the Julia Scientific Community:** Thank you to the core compiler and runtime contributors, the maintainers of `PrecompileTools.jl`, `PackageCompiler.jl`, `juliac`, and the `BinaryBuilder.jl` / `Yggdrasil` artifact infrastructure that makes reproducible cross-platform native libraries possible, as well as the authors of packages our runtime builds upon including `StaticArrays.jl`, `Distributions.jl`, `KernelAbstractions.jl`, `Ark.jl`, `HTTP.jl`, and `MsgPack.jl`.
- **Godot Engine 4 & GDExtension (`godot-cpp`):** For a lightweight, cross-platform 2D/3D engine with hardware-instanced `MultiMeshInstance3D` rendering and a clean C++ extension API.
- **Dear ImGui & ImPlot:** For enabling fast, interactive GPU-accelerated engineering charts directly inside the studio workspace.
- **Numerical & Documentation Ecosystems:** Upstream numerical projects (including `ducc` for fast Fourier transforms) and modern open documentation tooling (**Zensical**, **MathJax**, and **Mermaid**).

---

If you want to explore the benchmarks, inspect the open-source simulation core, or try the standalone Linux and Windows binaries:

- **HERMES Studio (Docs, Benchmarks, Example Models & Free Community Beta Binaries):** [`SouKot/HERMES-Studio`](https://github.com/SouKot/HERMES-Studio) and [Quickstart & Installation](../getting-started/installation.md) (compiled desktop binaries are free offline under the Community Edition EULA for personal learning, academic teaching, non-commercial research, and internal evaluation; documentation and example models are MIT).
- **Open-Core Simulation Source (AGPLv3, registered in Julia General):** [`SimCore.jl`](https://github.com/SouKot/SimCore.jl) and [`SimDES.jl`](https://github.com/SouKot/SimDES.jl) (commercial OEM dual-licensing available separately).
