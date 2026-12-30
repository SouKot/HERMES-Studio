# HERMES Studio Reference Manual

Welcome to the complete user manual for **HERMES Studio**, covering every viewport, dock panel, catalog block, inspector tab, telemetry plot, Script Studio workflow, and keyboard shortcut.

## Workspace Anatomy

![HERMES Studio Workspace Overview](../assets/studio-guide/01_workspace_overview.png)

*Annotated live Studio layout (`Hermes Light` theme): (1) `2D` | `3D` | `Flow` view switcher, (2) inline `▶ Run` / `Step` / clock controls, (3) left **Catalog** / **Outliner** dock, (4) active spatial authoring canvas, (5) right **Scene Properties** & 6-tab **Element Inspector**, and (6) persistent bottom **KPI & Speed** strip.*

## Main Navigation & `File` Menu Formats

| Menu / Region | Key Capabilities |
| :--- | :--- |
| **Top Bar Menus** | **About / License** (offline edition & active domains), **File**, **Examples** (grouped by DES, ABM & Hybrid, Verification Lab, Fire/CFD), **Tools** (Verification Dossier Builder, Live Vars, Optimization where entitled) |
| **Save & Export Formats** | **`.scenespec`** (Canonical JSON — human-diffable, ideal for Git), **`.scenespec.mp`** (Binary MessagePack for fast large-model I/O), **`.simviz`** (Portable Bundle), plus **`Import & Merge Scene...`** for composing sub-models |
| **View Switcher** | Toggle anytime between **`2D`** (floorplan & CAD authoring), **`3D`** (animated meshes, crowds & direct gizmos), and **`Flow`** (node/port process logic) |
| **Execution Controls** | **`▶ Run`**, single-step **`Step`**, step duration & unit selector (`s` / `m` / `h` / `d`), live clock (`t = 0.00 s`), and bottom-right **`Speed`** slider |
| **Floating Tool Windows** | **`Charts`** (SimPlot), **`Console`** (Engine Diagnostics Log), **`Scripts`** (Script Studio IDE + Julia REPL), **`Verification Dossier Builder`** |

!!! tip "Crash-Safe Autosave Recovery"
    HERMES maintains crash recovery snapshots automatically. If a session ends unexpectedly, HERMES Studio detects available recovery state at startup and lets you restore your unsaved scene edits cleanly.

## Manual Chapters

| Chapter | What You Will Learn |
| :--- | :--- |
| [Workspaces & Viewports](workspace-and-viewports.md) | 2D CAD floorplan tools, 3D camera + `W`/`E`/`R`/`G` gizmos, Multi-Level Floor Manager, Outliner, and undockable floating windows |
| [Catalog & Components](catalog-and-components.md) | Complete reference of all 10 component families (DES, ZPA Conveyors, Crowds, Hybrid Portals, Scopes, Data Tables, Experimental Fire/CFD) |
| [Inspector & Properties](inspector-and-properties.md) | Scene Parameters, all 6 Element Inspector tabs (`Process`, `Geometry`, `Ports`, `Rules`, `Hooks`, `Live`), **Product & Carrier Types**, and **Live Item Tracing** |
| [Flow Graphs & Subgraphs](flow-graphs-and-subgraphs.md) | Dynamic typed ports, wire shapes & latencies, grouping/subgraphs (`Ctrl+G`), and declarative `ControlNetwork` / PLC interlocks |
| [Charts & Live Telemetry](charts-and-live-telemetry.md) | **SimPlot** live charts, analytical reference curve overlays, bottom KPI status bar, Live Variable Dock, Data Tables, and PNG/CSV export |
| [Script Studio & Julia REPL](script-studio-and-repl.md) | Shared Script Modules, Element Lifecycle Hooks, Flow Guards, `Ctrl+S` live hot-swap, AST Safe Mode, `HermesAPI` autocomplete, and REPL |
| [Verification Dossier Builder](verification-dossier-builder.md) | Authoring `verification_dossier` milestone tables, pass/fail tolerances, chart target comparisons, and `Export MD` V&V reports |
| [AI Co-Pilot & MCP Bridge](mcp-ai-copilot.md) | Connect Antigravity, Claude, Codex, or Cursor over local stdio MCP for live undoable modeling, viewport capture, and safe-mode scripting |
| [Keyboard Shortcuts](keyboard-shortcuts.md) | Complete reference table of file, grouping, canvas, 3D gizmo, and Script Studio shortcuts |
