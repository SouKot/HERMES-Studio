# HERMES Studio

[![Release](https://img.shields.io/badge/release-v0.1.0--beta-blue)](https://github.com/SouKot/HERMES-Studio/releases/tag/v0.1.0-beta)
[![Docs](https://img.shields.io/badge/docs-GitHub%20Pages-2ea44f)](https://soukot.github.io/HERMES-Studio/)
[![Privacy](https://img.shields.io/badge/privacy-100%25%20offline%20%C2%B7%20zero%20telemetry-informational)](SECURITY.md)
[![SimCore.jl](https://img.shields.io/badge/Julia%20General-SimCore.jl%20v0.3.0-purple)](https://github.com/SouKot/SimCore.jl)
[![SimDES.jl](https://img.shields.io/badge/Julia%20General-SimDES.jl%20v0.2.0-purple)](https://github.com/SouKot/SimDES.jl)

**HERMES Studio** is a desktop 3D engineering simulation environment for **discrete-event systems (DES)**, **accumulating ZPA conveyors**, and **pedestrian crowd flow**, powered by a **Julia** solver engine, **Godot 4** 2D/3D viewports, and live **Dear ImGui / ImPlot** telemetry.

- **100% Offline, Zero Telemetry:** Models, analytics, and Community/Commercial license checks stay strictly local on your machine.
- **No Separate Runtime Required:** Ships as a self-contained desktop bundle — no Julia, Godot, or Python installation needed.
- **Open-Core Foundation:** Built on the registered open-source (AGPLv3) Julia packages [`SimCore.jl`](https://github.com/SouKot/SimCore.jl) and [`SimDES.jl`](https://github.com/SouKot/SimDES.jl).

---

## Live Studio Showcase

*Captured directly from the live HERMES Studio Community Edition (`v0.1.0-beta`).*

### 1. 3D ZPA Conveyors & Live SimPlot
![3D ZPA Conveyors and Live SimPlot Telemetry](docs/assets/media/01_zpa_conveyor_simplot.gif)

### 2. Multi-Level Terminal Crowds + Coupled DES Baggage Claim
![Multi-Story Airport Terminal Crowds and Baggage Claim](docs/assets/media/02_airport_crowd_des_3d.gif)

### 3. Embedded Script Studio Live Hot-Swap (`Ctrl+S`)
![Script Studio HermesAPI Live Hot-Swap](docs/assets/media/03_script_studio_hotswap.gif)

---

## Validation Maturity Matrix

| Domain | Solver Engine | Validation Status | Primary Verification & Benchmarks |
| :--- | :--- | :--- | :--- |
| **Discrete Events & Queueing** | `SimDES.jl` (Serial + `ConservativePDESEngine`) | **V&V Mature** | Analytical $M/M/1$, $M/M/c$ Erlang-C, Pollaczek–Khinchine, Jackson networks, MTBF/MTTR (`94.7%` `src/` coverage) |
| **Conveyors & Material Handling** | `SimDES.jl` ZPA / Indexing Conveyors | **V&V Mature** | Conservation of items, photo-eye zone handoff, accumulation zero-overlap invariants |
| **Pedestrian & Terminal Crowds** | `SimCrowd` (`CSM-V3`, `TTC`, `GCF`, `SFM`, `FMM`, `MLECM`) | **V&V Mature** | `58/58 MUST` scorecard (`0` failures), Weidmann FD, Seyfried, RiMEA `T1–T15`, ISO 20414 |
| **3D Fire & Smoke CFD** | `SimFluid` Low-Mach Solver | **Experimental Preview** | Preliminary Steckler compartment & Cleary detector interlock checks; full NIST FDS comparison suite queued |

Full derivations, verification tables, and reproducible benchmarks live in the [Documentation Portal](https://soukot.github.io/HERMES-Studio/).

---

## Quick Download & Verify (`v0.1.0-beta`)

| Platform | Archive | Size | SHA-256 | Status |
| :--- | :--- | ---: | :--- | :--- |
| **Linux (`x86_64`)** | [`HERMES-0.1.0-beta-linux-x86_64-community.tar.gz`](https://github.com/SouKot/HERMES-Studio/releases/tag/v0.1.0-beta) | `290 MB` | `88b55897b882c6f8a2c41443d02a06fab2d54f81f0075ceef04a060154d2eafa` | **Available now** |
| **Windows (`x86_64`)** | Portable `.zip` | — | — | Coming soon (upcoming beta update) |

### Verify & Launch on Linux (`x86_64`)

```bash
sha256sum -c HERMES-0.1.0-beta-linux-x86_64-community.tar.gz.sha256
tar -xzf HERMES-0.1.0-beta-linux-x86_64-community.tar.gz
cd HERMES-0.1.0-beta-linux-x86_64-community
./hermes --verify-only && ./hermes
```

*(Optional)* Install a desktop menu entry with `./install_desktop_entry.sh`. For OpenGL fallback, pass `./hermes --studio-arg --rendering-driver --studio-arg opengl3`.

### Community Edition (`v0.1.0-beta`) Scope & Limitations

- **CPU-only simulation solvers (GPU compute disabled):** Both `SimCrowd` and `SimFluid` execute strictly on multi-threaded CPU in the Community bundle. Your GPU is used only by Godot 4 for 3D Vulkan/OpenGL viewport rendering. GPU/CUDA solver acceleration (`SimCrowd` & `SimFluid` GPU kernels) is reserved for upcoming Pro/GPU builds.
- **Optimization add-on excluded:** `SimOptim` (multi-replication optimization studio) is not included in the Community bundle.
- **3D Fire & Smoke CFD (`SimFluid`):** Included as an **Experimental Preview on CPU**; not cleared for life-safety or regulatory reliance.
- **Platform availability:** Initial `v0.1.0-beta` ships Linux `x86_64` first; a portable Windows `x86_64` `.zip` is planned for an upcoming beta update.
- **Unsigned beta binaries:** OS code signing / notarization is planned for `v0.2.0`; verify downloads with SHA-256 and `./hermes --verify-only`.
- **Non-commercial license & export footer:** Free for learning, academic research, evaluation, and non-commercial prototyping (offline license valid through `2027-12-31`); exported charts, CSVs, and dossiers include a small Community Edition footer.

---

## Documentation, Examples & Benchmarks

- **Documentation Portal:** [https://soukot.github.io/HERMES-Studio/](https://soukot.github.io/HERMES-Studio/) — Installation, First 5 Minutes, Studio Reference, 3 Guided Tutorials, 279-helper `HermesAPI` Reference & 25-recipe Cookbook, Verification Dossier, and Troubleshooting.
- **Standalone Example Models:** [`examples/`](examples/README.md) — 6 tutorial `.scenespec.json` packs (`t01`–`t03`) and 3 showcase models (`File → Open` in Studio).
- **Reproducible Benchmarks:** [`benchmarks/`](benchmarks/README.md) — standalone scripts comparing `SimDES.jl` and `SimCrowd` against peer libraries (`ConcurrentSim.jl`, `DiscreteEvents.jl`, `SimPy`, `Agents.jl`, `JuPedSim`).
- **Open-Core Julia Packages:**
  - [`SouKot/SimCore.jl`](https://github.com/SouKot/SimCore.jl) — discrete-event kernel & utilities (`Pkg.add("SimCore")`)
  - [`SouKot/SimDES.jl`](https://github.com/SouKot/SimDES.jl) — queueing, resource, ZPA conveyor & conservative PDES engine (`Pkg.add("SimDES")`)

---

## Feedback & Community

- Found a bug or installation issue? Open a [Bug Report](https://github.com/SouKot/HERMES-Studio/issues/new/choose).
- Have a model to share, a `HermesAPI` question, or a feature request? Join [GitHub Discussions](https://github.com/SouKot/HERMES-Studio/discussions).

---

## Licensing

- **HERMES Studio Compiled Binaries (GitHub Releases):** Free **Community Edition EULA** for personal learning, academic research, open evaluation, and non-commercial prototyping (pre-bundled offline license valid through `2027-12-31`). Commercial/Indie licenses for client-billed deliverables and production commercial deployments are planned for `v0.2.0` — open a Discussion if you need commercial terms early.
- **This Repository (`docs/`, `examples/`, `benchmarks/`):** **MIT License**.
- **Upstream Open-Core Packages (`SimCore.jl`, `SimDES.jl`):** **AGPLv3** (commercial OEM dual-licensing available).

See [`LICENSE`](LICENSE) for full terms and [`SECURITY.md`](SECURITY.md) for offline verification details.
