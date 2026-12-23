# Troubleshooting, Logs & Filing Issues

## 1. Graphics Driver, Viewport & HiDPI Issues

- **Black 3D viewport or Vulkan driver error (older GPUs / VMs / RDP):**
  Launch HERMES Studio with Godot's OpenGL 3 Compatibility backend via `--studio-arg`:

  === "Linux"

      ```bash
      ./hermes --studio-arg --rendering-driver --studio-arg opengl3
      ```

  === "Windows"

      ```powershell
      .\hermes.exe --studio-arg --rendering-driver --studio-arg opengl3
      ```

- **Linux Wayland / X11 Scaling:** If UI fonts appear overly small on a 4K display under XWayland, run with XWayland or Godot display scale environment settings matching your desktop compositor, or increase **Script Studio** code font size directly in the Script Studio toolbar.

## 2. License, Integrity & Startup Verification

Run the built-in supervisor verification check without launching the GUI:

=== "Linux"

    ```bash
    ./hermes --verify-only
    ```

=== "Windows"

    ```powershell
    .\hermes.exe --verify-only
    ```

This checks:
1. **`hermes.blake2b` Integrity:** Confirms `bin/hermes-studio`, the `godot-simplot` GDExtension, `hermes-engine`, `libhermes_fft`, and `sys.so` match their sealed BLAKE2b-256 hashes.
2. **Offline Ed25519 License Validation:** Resolves `--license` → `HERMES_LICENSE_PATH` → `~/.hermes/license.lic` (`%USERPROFILE%\.hermes\license.lic` on Windows) → `./license.lic`.

You can also inspect active edition status, enabled domains, and expiry inside the app by clicking **About / License** on the top menu bar.

## 3. Windows SmartScreen & Antivirus False Positives

1. Always verify your download against the `.sha256` file from GitHub Releases (`Get-FileHash ... -Algorithm SHA256`).
2. If Windows SmartScreen warns *"Windows protected your PC"* on an unsigned community preview build, click **More info** -> **Run anyway**.
3. If an endpoint antivirus quarantines `hermes.exe` or `hermes-engine.exe` locally after extraction, inspect the quarantined file's SHA-256 hash against the Release manifest and add a local folder exclusion if clean.

## 4. Common Diagnostics & Authoring Pitfalls (`v0.2.0`)

- **Disconnected Conveyor / Station Warnings:** HERMES validates open conveyor outlets and stations continuously. An open downstream warning means the conveyor outlet is disconnected and will block items rather than silently dropping them. Connect the output port or click the row in the **Diagnostics** bar to jump straight to the element.
- **Hooks Not Firing:** Ensure **`Call Function`** has **`Enable`** checked and matches an existing function name in `scripts/hooks.jl` (or click **`Dry-Run`** inside the **Hooks** tab to test execution immediately). Use `println` or `log_event!` and check **Live Vars & Logs** to inspect runtime output.
- **AST Safe Mode Blocking a Function:** Shared `.scenespec.json` and `.hermes` bundles forbid OS shell/file/eval calls (`run`, `open`, `eval`, `ccall`). Rewrite using built-in `HermesAPI` helpers, or inspect `Scripting -> Sandbox Rules`.
- **Upgrading Legacy `.scenespec.json` Files to Project Folders:** Open the scene and click **File -> Save Project Folder...** or **File -> Export Portable Bundle (`.hermes`)...** so scripts live cleanly under `scripts/`.

## 4. Where Logs, Preferences & Exports Are Saved

- **Live Diagnostics inside Studio:** Click **`Console`** in the top-right bar to inspect live engine startup options, bridge messages, and simulation diagnostics.
- **License Directory:** `~/.hermes/` (Linux) or `%USERPROFILE%\.hermes\` (Windows).
- **Godot Studio User Data (`user://` — UI Preferences, CSV Exports, 300 DPI PNGs, Dossier Markdown):**
  - **Linux:** `~/.local/share/godot/app_userdata/<HERMES app folder>/` (contains `hermes_ui_prefs.cfg`, `simplot_export_*.csv`, and `dossier_*.md`)
  - **Windows:** `%APPDATA%\Godot\app_userdata\<HERMES app folder>\`
  *(Exact resolved paths also appear in the status footer after clicking **`📄 Export MD`** or **`💾 Export CSV`**.)*

## 5. Filing a Clean GitHub Issue

When an error toast appears in HERMES Studio, click **`Copy Debug Info for GitHub Issue`** inside the diagnostic dialog:

- Copies a clean Markdown report (OS, edition/tier, sanitized error summary, and active context) directly to your clipboard.
- **Automatic Privacy Scrubbing:** Local usernames, home directories, environment tokens, and internal paths are scrubbed automatically before clipboard copy.
- When opening an issue on GitHub, paste that block and—if possible—attach a minimal `.scenespec` JSON file reproducing the problem.
