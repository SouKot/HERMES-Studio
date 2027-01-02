# Installation & System Requirements

<span class="hermes-badge hermes-badge--community">Community Edition · v0.3.0-beta</span>
<span class="hermes-badge hermes-badge--mature">100% Offline · Zero Telemetry</span>

**HERMES Studio** ships as a single relocatable desktop bundle containing:

- The native `hermes` / `hermes.exe` supervisor (Ed25519 offline license guard + BLAKE2b-256 integrity verifier).
- Stripped **Godot 4.7.2** Studio GUI (`hermes-studio` / `hermes-studio.exe`) + C++20 `godot-simplot` (Dear ImGui / ImPlot) GDExtension.
- Relocatable, source-free compiled Julia simulation engine (`bin/hermes-engine`) + BSD-3 `ducc.fft`.
- Curated starter scenes (`examples/`) and a pre-bundled Community Edition license (`license.lic`, valid through `2027-12-31`).

**No separate Julia, Godot, Python, or package-manager installation is required.**

## Minimum & Recommended Hardware

| Resource | Minimum (DES / Medium Crowd) | Recommended (Large 3D / Multi-Core PDES / CFD Preview) |
| :--- | :--- | :--- |
| **OS** | Ubuntu 22.04+ / Debian 12+ / Fedora 39+ (`x86_64`), or Windows 10/11 (`x86_64`) | Ubuntu 24.04 LTS or Windows 11 (`x86_64`) |
| **CPU** | 4-core `x86_64` processor | 8+ physical cores (speeds up `ConservativePDESEngine` & `SimCrowd`) |
| **RAM** | 8 GB | 16 GB+ |
| **GPU / Graphics** | Vulkan 1.2 or OpenGL 3.3 capable GPU (`--rendering-driver opengl3` fallback supported) | Discrete NVIDIA / AMD GPU (`1080p` / `1440p` display) |
| **Disk Space** | ~1.5 GB unpacked | 2 GB+ SSD |

## Platform Installation

=== "Linux (x86_64)"

    1. Download `HERMES-0.3.0-beta-linux-x86_64-community.tar.gz` and `HERMES-0.3.0-beta-linux-x86_64-community.tar.gz.sha256` from GitHub Releases.
    2. Verify the download checksum:

        ```bash
        sha256sum -c HERMES-0.3.0-beta-linux-x86_64-community.tar.gz.sha256
        ```

    3. Extract to a directory on a native POSIX filesystem (such as `$HOME/apps` or `/opt`):

        ```bash
        tar -xzf HERMES-0.3.0-beta-linux-x86_64-community.tar.gz
        cd HERMES-0.3.0-beta-linux-x86_64-community
        ```

    4. Verify cryptographic binary integrity and bundled Community license without opening a GUI window:

        ```bash
        ./hermes --verify-only
        ```

    5. Launch HERMES Studio:

        ```bash
        ./hermes
        ```

    6. *(Optional)* Register a desktop application menu entry (`~/.local/share/applications/hermes-studio.desktop`):

        ```bash
        ./install_desktop_entry.sh
        ```

=== "Windows (x86_64)"

    1. Download `HERMES-0.3.0-beta-windows-x86_64-community.zip` and its `.sha256` checksum file from GitHub Releases.
    2. Verify the archive hash in PowerShell:

        ```powershell
        Get-FileHash .\HERMES-0.3.0-beta-windows-x86_64-community.zip -Algorithm SHA256
        ```

    3. Extract the `.zip` into a local folder (for example, `C:\Tools\HERMES\`) and open a terminal inside the extracted directory.
    4. Run a headless integrity & license check:

        ```powershell
        .\hermes.exe --verify-only
        ```

    5. Double-click **`hermes.exe`** (or run `.\hermes.exe` from PowerShell).

    !!! info "Unsigned Beta Notice (Windows SmartScreen)"
        Early `v0.3.0-beta` releases are not yet signed with a Microsoft Authenticode OV/EV certificate, so Windows Defender SmartScreen may display *"Windows protected your PC"*. Once you have confirmed the SHA-256 hash matches GitHub Releases, click **More info** and then **Run anyway**.

## Command-Line Flags (`hermes` / `hermes.exe`)

Pass flags directly to the `hermes` supervisor executable to customize threads, rendering backends, IPC ports, or license paths:

| Flag | Default | Description |
| :--- | :--- | :--- |
| `--verify-only` | Off | Verifies `hermes.blake2b` (BLAKE2b-256 hashes of Studio, GDExtension, and Engine) and validates the active `.lic` file without starting the GUI. |
| `--license <path>` | Auto-discovered | Uses a specific signed Ed25519 `.lic` file instead of default discovery order. |
| `--manifest <path>` | `./hermes.blake2b` | Overrides the path to the child-binary BLAKE2b integrity manifest. |
| `--port <port>` | Auto-selected | Sets the localhost IPC port used between HERMES Studio and `hermes-engine`. |
| `--engine-arg <arg>` | — | Forwards an argument to `hermes-engine` (repeat per argument, e.g. `--engine-arg --threads=8 --engine-arg --fluid=cpu`). |
| `--studio-arg <arg>` | — | Forwards an argument to Godot Studio (for example, `./hermes --studio-arg --rendering-driver --studio-arg opengl3`). |
| `--mcp` | Off | Launches the built-in local stdio JSON-RPC 2.0 MCP server (**Verified**, 18 tools). Supports `--workspace`, `--attach`, `--script-policy`, and `--allow-scripts` — see [MCP AI Co-Pilot](../studio-guide/mcp-ai-copilot.md). |

## License Resolution & Edition Boundaries

The launcher resolves license files strictly locally using this precedence order:

1. Explicit `--license <path>` CLI argument
2. `HERMES_LICENSE_PATH` environment variable
3. User home license: `~/.hermes/license.lic` (Linux) or `%USERPROFILE%\.hermes\license.lic` (Windows)
4. Bundled sibling license: `./license.lic` next to `hermes` / `hermes.exe` *(pre-bundled in Community Beta through `2027-12-31`)*

!!! tip "100% Offline Privacy Guarantee"
    HERMES performs **zero telemetry, zero analytics uploads, and zero network license checks**. You can verify your model's active license, domains, and expiry anytime in **About / License** on the Studio top bar.

### Community vs. Commercial Editions

| Aspect | Community Edition (`v0.3.0-beta`) | Commercial Licenses (`Indie` / `Pro` / `Enterprise`, upcoming) |
| :--- | :--- | :--- |
| **Permitted Use** | Learning, academic research, open evaluation, non-commercial prototyping | Client-billed deliverables, consulting, commercial digital twins |
| **Active Domains** | `core`, `des`, `crowd`, `studio_fx`, `verification`, `fluid` *(Experimental Preview on CPU)* | Commercial domain packs, multi-core/GPU compute tiers, team/air-gap options |
| **Solver Compute & Add-Ons** | Multi-threaded CPU solvers only (GPU used for 3D viewport rendering only; CUDA/GPU solver compute and `SimOptim` excluded) | Multi-core CPU + GPU/CUDA solver acceleration (upcoming Pro/GPU builds) & optional `SimOptim` pack |
| **Charts, CSV & Dossier Exports** | Full interactive PNG, CSV & Verification Dossier Markdown exports with a subtle **Community Edition** attribution footer | Clean unbranded client deliverables & standalone read-only Viewer exports |

Next: follow [Your First 5 Minutes in HERMES Studio](first-5-minutes.md) or browse the [Studio Reference Manual](../studio-guide/index.md).
