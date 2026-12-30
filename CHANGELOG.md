# Changelog

## [Unreleased]

## `v0.2.1-beta` — 2026-12-29 (Community Edition Beta)

Incremental update to **HERMES Studio** focused on visual clarity, customizable products and carriers, live debugging, smoother playback on large models, multi-floor crowd reliability, and a **Beta Preview** built-in **Local AI / MCP Server (`hermes --mcp`)**.

### Highlights at a Glance
- **Custom Products, Carriers & 3D Pallet Packing:** Define reusable product and pallet types with custom sizes, shapes, colors, and automatic 3D pallet packing.
- **Click-to-Trace Live Items:** Click any active product while running or paused—even inside a pallet—to recolor or inspect it live as it moves through your facility.
- **Redesigned 3D Stations & ~15× Faster Playback:** Upgraded 3D visuals for all 13 discrete-event stations, added a selectable 2D/3D Geometry Library, and dramatically sped up live viewport streaming.
- **Zero-Restart Visual Edits & Clearer 2D Labels:** Adjust colors, queue display modes, and label styles without resetting your run, with crisp screen-sized labels that separate cleanly as you zoom in.
- **Local AI / MCP Server (Beta Preview):** Connect AI assistants directly to HERMES Studio (`hermes --mcp`) to build, validate, run, and analyze models.

### Added
- **Product & Carrier Types with Automatic 3D Pallet Packing:** Define reusable product and carrier blueprints in the new **Product & Carrier Types** Outliner section (with a live 3D turntable preview). Customize `L × W × H` dimensions, colors, finishes, weight, conveyor pitch, stackability, and 5 new shapes (**Carton**, **Crate**, **Tray**, **PCB Board**, **Bottle**), bind them on Sources, Servers, and Combiners, and let Combiners auto-calculate carrier capacity from volume and weight limits with overflow warnings.
- **Live Item Tracing & Inspection:** Click any active item in 2D, 3D, or the Outliner while running or paused to override its color (via 6 one-click debug trace swatches or a color picker), shape, size, priority, or custom attributes on the fly—making it easy to track a single part through bottlenecks.
- **Redesigned 3D Stations & Selectable Geometry Library:** Refreshed all 13 discrete-event station models (including glass-hood CNC enclosures for Servers, roller-bed Diverters, and recessed Storage Racks) and added a Geometry Library picker to switch between multiple 2D footprints and 3D presets per station.
- **Faster Styling Tools (Batch Edit, Swatches & Format Painter):** Added curated industrial accent color swatches with 1-click reset, multi-selection **Batch Visual Appearance** editing (with single-step Undo), right-click **Copy / Paste Visual Style** across 2D and 3D viewports, and live visual capacity hints in the Queue inspector.
- **Zero-Restart Display Edits & Restart Banner:** Changing colors, label styles, hide/lock toggles, or queue display layouts now updates immediately while running or paused without resetting the simulation. When you edit physics or process logic mid-run, a clear **Restart Required** banner appears and changes `▶ Run` to `↻ Restart`.
- **Crisper 2D Labels & Live Stat Pills (`Aa` Menu):** Floating station names and live KPI pills now stay at a fixed readable screen size by default so crowded labels spread apart cleanly when zooming in (or switch back to scaling with the canvas). Added independent **Name Size** and **Stat Size** controls, **Auto-Declutter Overlaps** (keeping hovered and selected items on top), and optional mini fill/utilization bars.
- **Local AI / MCP Server (`hermes --mcp`, Beta Preview):** Built-in Model Context Protocol server and in-Studio status/setup dialog enabling AI assistants to build, validate, auto-layout, run, and compare simulations either live in HERMES Studio (with undoable edits and optional review approval) or in fast headless batch mode. *Beta Preview verified with Antigravity; broader multi-client evaluation is planned for `v0.3.0-beta`.*
- **New Documentation & Engineering Blog:** Added the [MCP AI Co-Pilot Guide](docs/studio-guide/mcp-ai-copilot.md), a **Queue vs. Diverter** comparison guide with 5 worked examples, and the engineering blog post *Coupling Julia into Godot 4*.

### Changed
- **~15× Faster Live Playback on Large Models:** Rewrote live viewport streaming to send ~4.4× less data and decode snapshots ~15× faster, keeping 2D and 3D playback smooth even with ~1,000 active items and 50 storage racks.
- **Queue Layout & Overflow Controls:** Choose how queues arrange items (**Line**, **Multi-Lane Grid**, or **Stack**), cap visible stack height (**Max Visual Layers**), and show an exact `+N` overflow badge in both 2D and 3D when queues grow deep while always keeping any selected item visible.
- **Distinct 3D Product Edges & Improved Lighting:** Added subtle beveled edges and carton seams on 3D products so adjacent items stay visually separate, upgraded soft studio shadows and fill lighting for Light and Dark themes, and scaled 3D items to match their physical dimensions.
- **Cleaner 2D Blocks & External Badges:** Moved live KPI counters into high-contrast pills below each block, placed hook (`ƒ`) and lock (`🔒`) badges outside block interiors so they never overlap text, and dimmed interior labels while items are present.
- **Non-Overlapping Station Layouts:** Enforced configurable item spacing (`0.14 m` default) across queues, multi-server stations, combiners, and separators so parts sit cleanly without overlapping.
- **Faster Single-Station 3D Updates:** Changing a station's 3D preset, accent color, or visibility now updates only that station in place instead of rebuilding the whole 3D scene.

### Fixed
- **Multi-Floor Airport Terminal Crowd Flow:** Fixed a regression that caused pedestrians to stall or drift off floor slabs in the Multi-Story Airport Terminal showcase. All passengers now complete multi-floor journeys cleanly (`74/74` inbound, `40/40` outbound) with zero floor overhangs, furniture clipping, or ghost walkers.
- **Diverter Queue Draining & Backpressure:** Changed default Diverter capacity from `100` to `1` so Diverters apply realistic upstream backpressure instead of draining upstream queues into hidden capacity.
- **Consistent 2D & 3D Queue Counts and Movement:** Fixed 2D queue items occasionally freezing during live runs, aligned 2D queue pills to match exact 3D item counts (including items parked at the exit), and colored queued items consistently across 2D, 3D, and the Outliner.
- **Light-Theme Popups & Blank Detached Windows:** Fixed the `2D Labels & Stats` (`Aa`) popover rendering with a black background in Light theme, fixed detached windows (such as ABM Settings and Save Template) opening blank until resized, and improved Light-theme contrast in Optimization dialogs.
- **Shift Schedule "Visible in 3D" Toggle & Product Elevation:** Fixed toggling **Visible in 3D** on Shift Schedules not showing the 3D totem, made hiding 3D meshes work consistently across all element types, and fixed product elevations so items rest flush on floor pads and stacked queue layers keep their vertical offset.
- **Focus Label Mode Overlap:** Refined **Focus** label mode so unselected neighbors hide their live stat pills, preventing hovered station names from being covered.
- **Screenshots, Outliner Nesting & Charts:** Fixed large 3D screenshot captures over MCP failing above 64 KB, kept live items properly nested under their current station in the Outliner, removed empty placeholder panels in single-chart views, and eliminated visual flickering on wooden pallet slats.

### Security
- **Sandboxed AI Scripting & Workspace Isolation:** The MCP server confines all file operations to your active workspace, validates inputs, and requires human review before custom scripts run by default (`--script-policy=review`, with `--script-policy=disabled` for no-script mode and opt-in `--script-policy=safe_auto` for sandboxed Safe Mode execution).
- **Hardened & Portable Release Packages:** Community bundles exclude unused GPU kernel files, strip host build paths from compiled binaries, require launch through the verified `hermes` launcher, and resolve bundled examples reliably on any machine.

### Download Verification (`v0.2.1-beta`)
- **Linux (`x86_64`):** `HERMES-0.2.1-beta-linux-x86_64-community.tar.gz` (`297 MB`)
  - SHA-256: `f33a2ce2f61fe6d059858c1dbaed46b7e128f1eeb9834eb6a472b94a42aa7fae`
  ```bash
  sha256sum -c HERMES-0.2.1-beta-linux-x86_64-community.tar.gz.sha256
  tar -xzf HERMES-0.2.1-beta-linux-x86_64-community.tar.gz
  cd HERMES-0.2.1-beta-linux-x86_64-community
  ./hermes --verify-only && ./hermes
  ```
- **Windows (`x86_64`):** `HERMES-0.2.1-beta-windows-x86_64-community.zip` (`284 MB`)
  - SHA-256: `e3119ab20e1651fd25b943807be412621e51106cf68953590c57c5e352169e1b`
  ```powershell
  Expand-Archive HERMES-0.2.1-beta-windows-x86_64-community.zip -DestinationPath .
  cd HERMES-0.2.1-beta-windows-x86_64-community
  .\hermes.exe --verify-only
  .\hermes.exe
  ```

---

## `v0.2.0-beta` — 2026-12-23 (Community Edition Beta)

Major upgrade to **HERMES Studio**, built on [`SimCore.jl v0.4.0`](https://github.com/SouKot/SimCore.jl) and [`SimDES.jl v0.3.0`](https://github.com/SouKot/SimDES.jl), adding full manufacturing & material-handling modeling (`combiner`, `separator`, `diverter`, `resource_pool`, `storage_rack`, `path_network`, `transporter`, `shift_schedule`), 7-state bottleneck diagnostics, Project Folders (`hermes.project.json`) + `.hermes` bundles, multi-seed replications with 95% Student-$t$ CIs, an accessible `Learn Simulation` portal (`T01–T08`), and Zero-IR AOT solver worker isolation.

### Added
- **7-State Station Accounting & Bottleneck Diagnostics (`V2.2a`):** Servers now track mutually exclusive `Working`, `Setup`, `Starved`, `Blocked`, `Waiting Resource`, `Failed`, and `Off-Shift/Paused` percentages (fixing blocked/paused utilization inflation), Roser active-period `bottleneck_score_pct`, a live 7-color Inspector state bar, and a 1-click **Bottleneck & State Breakdown** stacked bar chart in SimPlot.
- **Flow Transformation & Routing Blocks (`V2.2b`):** Added `combiner` (`:pack`, `:join`, `:batch` with per-port BOM staging, key matching, and batch timeout), `separator` (`:unpack`, `:dismantle`, `:clone` with multi-port discharge and stagger intervals), and `diverter` (zero-delay option, 8 routing strategies + custom hook, and overflow/reroute blocking modes) across `SimDES`, `HermesAPI` (`batch_size`, `set_batch_size!`, `staging_count`, `unbatch!`, `pending_unpacked`, `diverter_counts`), `GodotBridge` (containment-aware WIP/flow balance & `on_batch_ready`/`on_member_released`/`on_route` hooks), Godot 2D/3D procedural blocks + Inspector editors, and showcase **`Kitting, QC Diverter & Depalletizing Cell (V2.2b)`**.
- **Material Handling, Storage, Shared Labor & Guidepaths (`V2.2c` + `V2.2c-6`):** Added `resource_pool` (stationary & walking crews with atomic multi-pool canonical locking, skills, and shift/preemption support), `storage_rack` (3D `Bays × Levels × Depth` slots, 7 putaway + 6 retrieval rules, dwell/lift timing, and 2D/3D live bay heatmaps), `path_network` (multi-network Dijkstra + dynamic `A*` detouring + corridor reservations + cycle deadlock detection + interactive 2D Path Editor with entity face docking, `follow_entity` sync, directional arrows, Connectivity Matrix, and opt-in Legend bar), `transporter` (`agv`/`forklift`/`tugger` automatic & manual driver-seize fleets + zero-code wire pickup/delivery), and showcase **`Warehouse AGV, Forklift & Shared Operators (V2.2c)`**.
- **First-Class `Shift Schedule` Block, Multi-Mode Failures & Changeover Matrix (`V2.2a`):** Added the `shift_schedule` catalog block (with cyclic windows, breaks, capacity scaling, and end-of-shift interruption policies), `element_ref` schedule binding on stations/sources, multi-mode Failure Profiles (`operating_time` default, `calendar_time`, `cycle_count`, Weibull/Lognormal/Gamma/etc.), declarative SKU Changeover Matrix editor, `HermesAPI` helpers (`shift_capacity_scale`, `shift_label`, `station_state`, `station_state_pct`), and showcase example `CNC & Assembly Bottleneck Analysis (V2.2a)`.
- **Multi-Seed Replications, 95% Student-$t$ Confidence Intervals & Custom KPI Picker (`V2.0` + `V2.2e`, Community-Enabled):** Run multiple independent simulation seeds with configurable warm-up periods from the toolbar (`📊 Run Replications & CIs`), inspect live progress streaming, full 7-state per-station bottleneck breakdowns (sorted by bottleneck score), ResourcePool/Transporter fleet utilization and travel distance, Crowd egress metrics, and auto-discovered custom script KPIs (`world.globals`, counters, gauges, tallies) with exact Student-$t$ CIs, filter displayed & exported columns live via **`Select KPIs...`**, and export filtered CSV reports.
- **Project Folder Workflow (`hermes.project.json`) & `.hermes` Portable Bundles (`V2.1`):** Save and open unpacked Project Folders (`model.scenespec.json`, `scripts/*.jl`, `assets/`), auto-reload scripts edited in external IDEs (VS Code / Neovim) while ignoring unrelated files in the folder, and export/import portable `.hermes` ZIP archives containing only manifest-declared project files.
- **Accessible Docs Portal Overhaul, `T01–T08` Studio Tutorials & Comprehensive Hooks Guide (`V2.4`):**
  - Added a 5-page **Learn Simulation** conceptual track (`concepts/`) teaching DES foundations, variability & Little's Law, 7-state bottlenecks, operating-time wear, changeovers, fixed `path_network` vs. continuous `SimCrowd` movement, and statistical replications (`law2015`, `banks2010`, `hopp2011`, `roser2002`).
  - Shipped **8 verifiable tutorials (`T01–T08`) + Conveyor Labs** (`t01–t08` Starter & Completed `.scenespec.json` / `.hermes` bundles), registered `T04` (Open 3-Node Jackson Network, zero code) and `T08` (Project Folder & Custom SLA KPIs) in Studio's `Examples` menu, added the **Comprehensive Hooks & Custom Logic Guide** (`scripting/hooks-guide.md` with decision matrix + 10 AST-validated recipes), and captured **18 annotated PNGs + 2 looping GIFs/MP4s** directly from live Studio.

### Changed
- **Overhauled Hooks UX, Safe Mode Linter & `HermesAPI` Essentials (`V2.1`):**
  - Empty hooks default to **`Call Function`** (`Quick 1-liner` for short inline rules) with 1-click **`+ New Function`** stubs featuring plain-English parameter comments (`station`, `item`, `sim`), persistent left-tree active highlight in Script Studio, **`Dry-Run`** pre-flight execution, and `ƒ` badges on 2D nodes.
  - Hook `println(...)` / `print(...)` calls automatically stream to the **Live Vars & Logs** dock (`log_event!` is now in Essentials) and appear in `Dry-Run` results.
  - Bidirectional hook visibility in Script Studio: expandable function outlines under each `.jl` module with `[element.event]` caller badges, `ƒ event → fn` labels in the Explorer tree, and a cursor-tracked **`Used by:`** bar above the code editor with clickable links to each bound hook slot.
  - Added debounced `250 ms` pre-run AST Safe Mode linter, an in-Studio **`Sandbox Rules`** reference modal, and an **`Essentials (~45)`** helper browser toggle spotlighting everyday `HermesAPI` verbs while filtering deprecated aliases.
- **Studio Ergonomics, 2D Canvas Typography, Theme Flexibility & CAD Zone / Label Authoring (`V2.0` + `V2.2`):**
  - Highlighting/dragging wires now illuminates compatible destination ports; clicking diagnostics focuses the offending block on canvas or jumps directly to the error line in Script Studio; added `?` keyboard-shortcuts cheat-sheet overlay and Windows/macOS live CPU/memory hardware sensing (`WindowsHardwareProber` / `MacOSHardwareProber`).
  - Added dedicated MSDF canvas fonts for crisp zoomed labels, unified theme tokens across Path Editor toolbars, pills, conveyor gizmos, Storage Rack bay badges, and Inspector Connectivity Matrix cells; added full CAD Zone GUI selection/Inspector (`Label`, `Color` swatches, `X/Y/W/H`, double-click rename, right-click menu, `Delete`); and made entity 2D floating labels interactive (`Labels: All (L)` `All`/`Compact`/`Focus`/`Off` toggle, drag-to-reposition with leader line, double-click rename, right-click quick actions, and `Aa` + per-entity Font Family/Weight/Size/Named Color styling defaulting to `Theme Default (Auto)`).
- **Refreshed Studio Guide & Auto-Synced `309` `HermesAPI` Reference (`V2.4`):** Updated all Studio Guide pages including **Project Folders & Portable Bundles**, and auto-synced **`309` `HermesAPI` helpers** with an `Essentials` quick reference.

### Fixed
- **`SimDES` Downstream Pull Guard (`port_intake.jl` & `dispatch.jl`):** Downstream pull stations and diverters no longer steal unprocessed items out of active push-station or conveyor queues (`_des_can_pull_from_zone` + `_is_diverter_zone`), restoring exact Jackson network steady-state utilization and Little's Law WIP parity (`900.1 ± 7.6/hr`, `U1=49.12%`, `U2=49.08%`, `U3=38.12%`, `WIP=2.552 ± 0.082`).
- **Compiler `resource_requirements` & `path_docks` Scoping (`scenespec_compiler.jl`):** Moved `resource_requirements` and `path_docks` extraction to use `elem.properties` before the `hooks` early-continue guard so stations without hooks are never skipped and properties never leak across alphabetically sorted bundle elements.
- **Replication Runner Safety, Warm-Up & Diagnostic Formatting (`V2.2e`):** Fixed hook detection (`properties.hooks` & `flow_graphs`) so scripted/hooked models run safely in deterministic serial mode across replications, reset `ResourcePoolRuntime`/`TransporterRuntime`/`StorageRackRuntime` accumulators cleanly after warm-up, recorded true peak `max_queue_len`, and fixed severity filtering (`DIAG_ERROR` enum check) for clear diagnostic errors.
- **Physical End-Stop Blocking on Unconnected Outlets (`BlockAtOutlet`):** Disconnected conveyors, servers, queues, vertical connectors, and transfer stations no longer silently destroy finished products at an unconnected end. Items now physically stop and accumulate at the outlet/belt end-stop with upstream backpressure until wired to a downstream block or explicit `Sink`.
- **Dangling Flow Port & Fallback Warnings:** Both the live editor validator and Julia compiler now surface clickable warnings for unconnected `flow_out` ports, unfed `flow_in` ports, zero-sum routing weights (falling back to equal split), and crowd spawners without an `Exit Goal` (while keeping Crowd Flow Graph stations warning-free).
- **Conveyor Visual Curve Span Parity:** Fixed `conveyor_curve` length clamping (`max(6.0, min(15.0, len))`) and unrequested downstream auto-stretching so 2D/3D conveyor item coordinates stay strictly flush within the belt's rendered length (including belts shorter than `6 m` or disconnected mid-chain).
- **Standalone Live Server Launcher & Lab Accounting:** Fixed `live_simulation_server.jl` CLI execution inside `GodotBridge` (`_run_live_server_cli!`) so `./run_phase7c_demo.sh` launches cleanly without `Main` scope errors, and updated Conveyor Physics Lab conservation tracking to read `ZoneState.feeder_wait`, `pending_arrivals`, and `parked`.
- **Hook Function Picker & Script Studio Syntax Highlighting:** Filtered internal `print`/`println` hook wrappers out of the Inspector's `-- Select Function --` dropdown (removing internal source paths from method signatures), gave each Script Studio and Inspector code editor its own `CodeHighlighter` instance so Julia syntax colors remain active alongside the REPL, preserved the left-tree active file highlight across async library refreshes, and auto-scrolled to the target function when jumping from `+ New Function` or `Def ↗`.
- **Out-of-Process Crowd Worker `Ark.World` Lock Release (`worker_crowd_session.jl`):** Wrapped every `Ark.Query(...)` iteration in explicit `try ... finally Ark.close!(q) end` (fixing early-return lock leaks in `_detect_crowd_model` and `compute_worker_voronoi!`), preventing `InvalidStateException: cannot modify a locked world` when dynamic crowd spawners add agents in coupled scenes such as **Steckler Corridor** (`model_vv_abm_fluid_doorway`).
- **Missing Server-Hook Helper Exports (`HermesScripting.jl`):** Exported `set_service_time!`, `add_setup_time!`, `start_service!`, and `complete_service!` from both `HermesScripting` and `HermesAPI` so hooks using them execute without `UndefVarError` inside `Main.HermesUserModel`.
- **Interactive Tour Callout Alignment Across Displays & Title Updates (`onboarding_tour.gd`):** Enabled live `_process` target tracking while the tour is visible and transformed both rect corners across canvas transforms, keeping the highlight rectangle and pointer arrow locked onto toolbar buttons even when header titles widen or Windows HiDPI/maximize layouts settle a frame later.

### Security
- **Zero-IR AOT Solver Worker Isolation (`BP.4` / `BH.2`):** Moved `SimFluid` and `SimCrowd` solvers out of the monolithic runtime sysimage (`sys.so` / `sys.dll`) into isolated `--trim=safe --strip-ir --strip-metadata` worker binaries (`hermes-fluid-worker` & `hermes-crowd-worker`) over unlinked POSIX/Win32 shared memory (`solver_leaks=0`).
- **Native Hardening, Encrypted Templates & Offline Integrity:** Enabled hidden C++ symbol visibility, section GC, and linker version scripts (`0` leaked `_Z*` exports), build-path scrubbing, relocatable `$ORIGIN` worker RUNPATHs + bundled JLL artifacts, `minizip` support in AES-256 encrypted Godot release templates (so `.hermes` bundles open and export cleanly offline), and Ed25519 + BLAKE2b-256 manifest verification (`21/21` red-team gates PASS).

### Download Verification (`v0.2.0-beta`)
- **Linux (`x86_64`):** `HERMES-0.2.0-beta-linux-x86_64-community.tar.gz` (`293 MB`)
  - SHA-256: `fd41d81f0bdde6cc073b85219ff6f80b007bf90b31e72ccc9c62a70d5ce85cc3`
  ```bash
  sha256sum -c HERMES-0.2.0-beta-linux-x86_64-community.tar.gz.sha256
  tar -xzf HERMES-0.2.0-beta-linux-x86_64-community.tar.gz
  cd HERMES-0.2.0-beta-linux-x86_64-community
  ./hermes --verify-only && ./hermes
  ```
- **Windows (`x86_64`):** `HERMES-0.2.0-beta-windows-x86_64-community.zip` (`279 MB`)
  - SHA-256: `181bd183cd0fd9a4934fe0d6dd159be33311130f497eeabd1c2268fed6e8b65a`
  ```powershell
  Expand-Archive HERMES-0.2.0-beta-windows-x86_64-community.zip -DestinationPath .
  cd HERMES-0.2.0-beta-windows-x86_64-community
  .\hermes.exe --verify-only
  .\hermes.exe
  ```

---

## `v0.1.0-beta` — 2026-12-18 (Community Edition Beta)

First public Community Beta release of **HERMES Studio**, built on the registered open-core Julia packages [`SimCore.jl v0.3.0`](https://github.com/SouKot/SimCore.jl) and [`SimDES.jl v0.2.0`](https://github.com/SouKot/SimDES.jl) (both live in Julia General).

### Highlights
- **Self-Contained 3D Desktop Studio (No Julia/Godot/Python Install Needed):**
  - Native C++20 `hermes` supervisor with offline Ed25519 license check and BLAKE2b-256 binary integrity verification (`./hermes --verify-only`).
  - Stripped Godot 4.7.2 2D/3D workspace with embedded C++20 Dear ImGui / ImPlot (`godot-simplot`) live charts.
  - Pre-bundled offline Community Edition license (valid through `2027-12-31`), **100% offline with zero telemetry**.
- **V&V-Mature Simulation Domains:**
  - **Discrete Events & Queueing (`SimDES.jl`):** Serial and multi-core `ConservativePDESEngine`, validated against analytical $M/M/1$, $M/M/c$ Erlang-C, Pollaczek–Khinchine, Jackson networks, and MTBF/MTTR (`94.7%` `src/` coverage).
  - **Accumulating ZPA & Indexing Conveyors:** Physical photo-eye zone handoff, accumulation spacing, and zero-overlap invariants.
  - **Pedestrian & Terminal Crowds (`SimCrowd`):** `CSM-V3`, `TTC`, `GCF`, `SFM`, `FMM`, and `MLECM` solvers passing `58/58 MUST` verification checks (Weidmann FD, Seyfried, RiMEA `T1–T15`, ISO 20414).
- **Embedded Script Studio (`HermesAPI`):** 279 helper functions across 6 domains with live hot-swap (`Ctrl+S`), AST safe-mode firewall, and autocomplete.
- **First-5-Minutes Onboarding:** 2×2 Welcome Hub starter cards, 6-step guided speech-bubble tour, themed About/License panel, and sanitized error dialog with one-click debug info copy.
- **Documentation & Proof Suite:** 34-page Zensical docs portal at [https://soukot.github.io/HERMES-Studio/](https://soukot.github.io/HERMES-Studio/), 3 guided tutorials (`t01`–`t03`), 25 cookbook recipes, and standalone reproducible peer benchmarks.

### Packaging & Security
- Linux Community tarball shrunk from `361 MB` to **`290 MB`** (`sys.so` stripped of DWARF debug tables + `--strip-metadata`, `bin/julia` removed, `bin/hermes-engine` stripped).
- Optional proprietary modules (`SimOptim` and third-party commercial adapters) are excluded from Community bundles.
- Verified with `18/18` automated red-team gates (`51/51` Script Studio reflection probes blocked) and clean-`HOME` smoke tests (`T01 7200s`, `T03 100/100` cleared at `150s`).

### Download Verification (Linux `x86_64`)
- File: `HERMES-0.1.0-beta-linux-x86_64-community.tar.gz` (`290 MB`)
- SHA-256: `88b55897b882c6f8a2c41443d02a06fab2d54f81f0075ceef04a060154d2eafa`
- Verify & run:
  ```bash
  sha256sum -c HERMES-0.1.0-beta-linux-x86_64-community.tar.gz.sha256
  tar -xzf HERMES-0.1.0-beta-linux-x86_64-community.tar.gz
  cd HERMES-0.1.0-beta-linux-x86_64-community
  ./hermes --verify-only && ./hermes
  ```

### Community Edition Scope & Known Beta Limitations
- **CPU-only simulation solvers (GPU compute disabled):** All simulation solvers (`SimDES`, `SimCrowd`, and `SimFluid`) run on multi-threaded CPU in this Community bundle; your GPU is used only for 3D Godot viewport rendering. GPU/CUDA solver compute is reserved for upcoming Pro/GPU releases.
- **Optimization add-on excluded:** `SimOptim` is excluded from Community bundles.
- **Linux `x86_64` first:** A portable Windows `x86_64` `.zip` will be added in an upcoming beta update.
- **Unsigned beta binaries:** OS code signing / notarization is planned for `v0.2.0`. Always verify SHA-256 checksums above.
- **3D Fire & Smoke CFD (`SimFluid`):** Included strictly as **Experimental Preview (CPU-only)**; not cleared for life-safety or regulatory reliance.
- **Community export attribution:** Charts, CSVs, and Verification Dossier exports carry a small Community Edition footer.
