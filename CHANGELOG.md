# Changelog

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
