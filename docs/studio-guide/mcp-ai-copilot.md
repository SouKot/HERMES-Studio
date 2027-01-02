# AI Co-Pilot & MCP Bridge

!!! success "Verified Benchmark & Security Graduation"
    The built-in MCP server and Live Studio Bridge are **fully verified** across six published discrete-event textbook benchmarks (Arena, Simio, Law, Bozer–White AS/RS, Egbelu–Tanchoco AGVs, Roser shifting bottleneck, and SMT2020 semiconductor fab), eight evaluation workflows (one-shot synthesis, multi-turn compositional editing, broken-model debugging, paired CRN what-if comparisons, visual layout QA, Safe-Mode script boundaries, live-vs-batch parity, and live undo/redo + human-edit sync), blind zero-context AI testing, and `5,700+` adversarial security assertions. See [DES Verification](../verification/des-verification.md) for full cross-simulator tables.

HERMES Studio ships with a built-in **Model Context Protocol (MCP)** server directly inside the `hermes` executable (`hermes.exe` on Windows). Connect **Antigravity**, **Claude Desktop**, **Claude Code**, **OpenAI Codex**, or **Cursor** over local `stdio` JSON-RPC 2.0 to build, validate, simulate, and compare discrete-event, material-handling, and pedestrian crowd models in natural language with zero Python or Node runtime dependencies.

## How It Works

HERMES Studio follows a **Bring-Your-Own-AI** architecture: your preferred MCP client handles natural-language reasoning, while HERMES Studio serves as the live 2D/3D visual stage, high-speed simulation engine, and human-in-the-loop safety controller.

```mermaid
flowchart LR
    Client["External MCP Client (Antigravity, Claude, Codex, Cursor)"] <-->|"JSON-RPC 2.0 over stdio"| Launcher["hermes --mcp"]
    Launcher --> Engine["HERMES Simulation Engine (Catalog + Safe-Mode Scripts + Jail)"]
    Engine <-->|"127.0.0.1 Loopback + 256-bit Token"| Studio["Live HERMES Studio GUI (2D / 3D / Script Studio)"]
    Engine --> Files["Workspace .hermes / .json Models"]
```

### Strict GUI & Script Studio Parity

An AI client connected over MCP can **only** author components, ports, connections, distributions, flow graphs, and `HermesAPI` scripts that are 100% representable and editable in the HERMES Studio GUI and [Script Studio](script-studio-and-repl.md). There are no hidden AI-only primitives: every model an assistant builds opens cleanly in 2D/3D, inspects normally in the right-hand Inspector, and remains human-editable.

### Two Operating Modes

| Mode | When Active | What Happens | Best For |
| :--- | :--- | :--- | :--- |
| **Interactive Studio Mode** | HERMES Studio is open with **Local Live Studio MCP Bridge** enabled (`--attach=auto`). | Mirrors the human GUI workflow: model patches sync live to both 2D and 3D viewports with **1-click `Ctrl+Z` undo**; `sim_replications` opens Studio's **Multi-Replication Runner** before starting, streams live `0% -> 100%` progress, and honors the **Stop** button; `sim_run(execution_mode="studio_live")` compiles and plays animated 3D entities + live SimPlot waveforms; charts are authored declaratively via `chart_station`. | Interactive model building, live visual debugging, and guided exploration. |
| **Fast Headless / Batch Mode** | Studio is closed (`--attach=never`) or `execution_mode="fast"` is requested. | Runs pure in-process against `.hermes` / `.json` models inside your jailed workspace folder with zero GUI overhead. | Rapid analytical sweeps, multi-scenario CRN comparisons, and automated batch pipelines. |

---

## Quick Start (1-Click Setup Inside HERMES Studio)

1. Open HERMES Studio and click **`MCP: Off`** in the top toolbar (or open **`Tools -> AI / MCP Bridge...`**).
2. Toggle **Enable Local Live Studio MCP Bridge** on. The toolbar pill switches to **`MCP: Live`** (or **`MCP: Review`** if you choose Review Before Apply).
3. Choose a **Workspace Directory** where the AI is permitted to read and write `.hermes` / `.json` model files.
4. Select your **Studio Edit Mode** and **Script Studio Policy** (see [Security and Safety Controls](#security-and-safety-controls) below).
5. Pick your client tab (**Antigravity**, **Claude Desktop**, **Claude Code**, **Codex**, **Cursor**, or **Generic JSON**) and click **Copy Config**.
6. Paste the copied block into your client's MCP configuration file and restart or reload the client.

### Client Configuration Examples

Replace the binary path and workspace directory with your local installation paths (or use **Copy Config** inside Studio to fill them in automatically).

=== "Antigravity"

    Add to `~/.gemini/config/mcp_config.json`:

    ```json
    {
      "mcpServers": {
        "hermes-studio": {
          "command": "/opt/hermes-studio/hermes",
          "args": [
            "--mcp",
            "--workspace",
            "~/HERMES_Models",
            "--attach=auto",
            "--script-policy=review"
          ]
        }
      }
    }
    ```

=== "Claude Desktop"

    Add to `claude_desktop_config.json` (on Windows, escape backslashes as shown):

    ```json
    {
      "mcpServers": {
        "hermes-studio": {
          "command": "C:\\Program Files\\HERMES Studio\\hermes.exe",
          "args": [
            "--mcp",
            "--workspace",
            "C:\\Users\\YourName\\Documents\\HERMES_Models",
            "--attach=auto",
            "--script-policy=review"
          ]
        }
      }
    }
    ```

=== "Claude Code"

    Run in your terminal:

    ```bash
    claude mcp add hermes-studio -- /opt/hermes-studio/hermes --mcp --workspace ~/HERMES_Models --attach=auto --script-policy=review
    ```

=== "OpenAI Codex"

    Add to `~/.codex/config.toml`:

    ```toml
    [mcp_servers.hermes_studio]
    command = "/opt/hermes-studio/hermes"
    args = [
      "--mcp",
      "--workspace",
      "~/HERMES_Models",
      "--attach=auto",
      "--script-policy=review"
    ]
    ```

=== "Cursor"

    Add to `.cursor/mcp.json`:

    ```json
    {
      "mcpServers": {
        "hermes-studio": {
          "command": "/opt/hermes-studio/hermes",
          "args": [
            "--mcp",
            "--workspace",
            "~/HERMES_Models",
            "--attach=auto",
            "--script-policy=review"
          ]
        }
      }
    }
    ```

---

## Live Studio Interaction & Undo

When attached to a running HERMES Studio window:

- **1-Step Atomic Undo (`Ctrl+Z`) & Bidirectional Sync:** Every AI `model_patch` or `model_auto_layout` call is recorded as a single undoable transaction, and the MCP session automatically pulls the latest live canvas state from HERMES Studio after `undo` or whenever you edit a parameter manually in the GUI—so human edits are never overwritten between AI turns.
- **Visual Highlighting & Inspect:** Newly added or modified blocks pulse briefly on the 2D canvas. Click **Inspect** on the activity toast to focus and select the edited element immediately.
- **Review Before Apply Mode:** Switch **Studio Edit Mode** to **Review Before Apply** to stage every incoming AI edit in a review queue (`MCP: Review (N)`) with explicit **Approve & Apply** and **Reject** controls before your active canvas changes.
- **Viewport Visual Feedback & Overlay Controls:** Assistants can call `studio_control` (`switch_view`, `focus_element`, `frame_all`, `play`, `pause`, `reset`, `step`, `set_speed`, `undo`, `redo`, `set_crowd_heatmap`, `set_crowd_color_lens`, `set_grid_snap`) and `studio_capture_view` to inspect rendered 2D/3D PNG snapshots when verifying spatial layouts.

---

## Available MCP Tools & Resources

HERMES Studio exposes **18 structured tools** and **3 read-only reference resources** over MCP (including `cad_import` for workspace-jailed 2D ASCII `.dxf` floorplan import and calibrated blueprint underlays).

### Resources

| URI | Description |
| :--- | :--- |
| `hermes://catalog/components` | Complete schema of all 31 GUI-supported components (including `waiting_zone`, `snake_queue`, and custom Appearance / rotation schemas), ports, properties, distributions, routing sequences, crowd `flow_graphs_schema`, and defaults. |
| `hermes://catalog/script-api` | Reference summary of all 357 `HermesAPI` scripting helpers available in Script Studio. |
| `hermes://examples` | Index of built-in starter and verification example models available in your active edition. |

### Tools

| Category | Tool | Purpose |
| :--- | :--- | :--- |
| **Discovery** | `get_capabilities` | Active edition tier, licensed domains, script policy, and resource limits. |
| **Discovery** | `list_examples` | List built-in starter models filtered by category or paradigm. |
| **Discovery** | `get_component_catalog` | Inspect allowed component kinds, port schemas, distributions, and property bounds. |
| **Discovery** | `get_script_api` | Search `HermesAPI` helper signatures, descriptions, and domains. |
| **Authoring** | `model_load` | Start a blank model, load a built-in example, or open a workspace `.hermes`/`.json` file. |
| **Authoring** | `model_inspect` | Inspect scene metadata, element summary, connections, scripts, or detailed element properties. |
| **Authoring** | `model_patch` | Atomically add, update, or remove elements (including rotated crowd blocks), dynamic multi-branch ports, connections (including transfer `latency` and `transport` bindings), entity types, routing sequences, crowd/hybrid `flow_graphs` (`set_flow_graphs` / `upsert_flow_graphs` / `remove_flow_graphs` with automatic Flow Canvas layout), levels, and simulation settings (rolls back cleanly on any validation error). |
| **Authoring** | `cad_import` | Inspect or import 2D ASCII `.dxf` floorplans into walls, walkable rooms, exits, gates, and CAD zones, or attach/clear calibrated 2D blueprint image underlays (strict workspace path jail). |
| **Authoring** | `model_auto_layout` | Arrange a model cleanly using DAG topological layering without overlapping footprints. |
| **Authoring** | `model_validate` | Run full graph, port, property, and compiler diagnostics with actionable fix hints. |
| **Authoring** | `model_save` | Save the active model as `.hermes` or `.json` inside the jailed workspace directory. |
| **Scripting** | `script_edit` | List, upsert, or delete shared Julia modules, bind lifecycle hooks, set custom queue comparators, or dry-run a hook under Safe Mode. |
| **Simulation** | `sim_run` | Run a single deterministic simulation (`execution_mode="fast"` for instant in-process KPIs + 7-state breakdown, or `"studio_live"` for animated 3D + live SimPlot playback in Studio). |
| **Simulation** | `sim_replications` | Run $N$ independent replications with Student-$t$ confidence intervals. Defaults to Interactive Studio Mode when attached (opens Replication Runner before start with live progress and Stop button), or pass `execution_mode="fast"` for pure batch execution. |
| **Simulation** | `sim_compare_scenarios` | Compare Baseline against patched candidate scenarios using Common Random Numbers (CRN) and paired confidence intervals. |
| **Optimization** | `sim_optimize` | Run multi-objective parameter or topology optimization (**Requires HERMES Pro**; returns `ENTITLEMENT_DENIED` on Community Edition). |
| **Live Studio** | `studio_control` | Switch 2D/3D/Flow views, frame or focus elements, control playback, trigger `undo` / `redo`, toggle live crowd floor heatmaps (`set_crowd_heatmap`), collective pedestrian color lenses (`set_crowd_color_lens`), and 2D/3D grid snap (`set_grid_snap`), or open Studio panels (`open_replications`, `open_charts`, `open_bottleneck_chart`). |
| **Live Studio** | `studio_capture_view` | Capture a resized PNG snapshot of the active 2D or 3D Studio viewport. |

!!! warning "Experimental Preview: 3D Fire & Smoke CFD"
    When modeling fire burners, fluid domains, or vents via MCP, remember that the 3D fire and smoke CFD solver is an **Experimental Preview**. See the [Verification & Validation Dossier](../verification/index.md) for current validation boundaries.

---

## Security and Safety Controls

The MCP bridge is engineered with defense-in-depth so external AI clients cannot read outside your project, execute arbitrary host commands, or bypass edition boundaries:

1. **Jailed Workspace Directory:** All file reads and writes (`model_load`, `model_save`) are confined strictly to `.hermes` and `.json` files inside your chosen `--workspace` directory. Path traversal (`..`, encoded `%2e%2e`), outbound symlinks, control characters, and non-model extensions are rejected.
2. **Three-Mode Script Studio Policy:**
   - **`review` (Default):** The AI can author, AST-validate, and stage shared modules and lifecycle hooks, but execution is blocked until you review and approve the script changes inside HERMES Studio.
   - **`disabled`:** Declarative modeling only. All `script_edit` writes and hook modifications are blocked.
   - **`safe_auto`:** Enables autonomous execution of AI-authored scripts strictly inside hardened **AST Safe Mode** with a **Reflection Firewall** and **cooperative AST loop-fuel injection** (infinite loops and try/catch fuel-swallowing attempts abort automatically within the configured step and wall-clock budget). The interactive REPL (`eval_repl`) is permanently disabled over MCP.
3. **Loopback-Only Live Studio Bridge:** The local Studio bridge binds exclusively to `127.0.0.1`, requires a fresh ephemeral 256-bit bearer token stored with `0600` file permissions (removed on disable or shutdown), and blocks browser cross-origin (`Origin`) and DNS-rebinding (`Host`) requests with HTTP `403`.
4. **Resource Caps & License Parity:** Payload sizes (`5 MiB`), element counts (`500`), simulated horizon (`365 days` / `31,536,000 s`, guarded by strict `60 s` wall-clock and loop-fuel budgets), and replication counts (`100`) are strictly bounded. `hermes --mcp` enforces the same offline cryptographic license check as GUI launches.

---

## Example Prompts to Try

Once connected, try asking your AI assistant:

> **1. Build & Analyze a Manufacturing Line**
> "Create a blank HERMES model with a Source (exponential interarrival mean 3 s), a Queue (capacity 40), two parallel CNC Servers (triangular service time 4 / 5.5 / 8 s with 5% failure rate), a QC Diverter (92% pass to Sink, 8% rework loop back to Queue), and an Operator Resource Pool of 2 technicians. Auto-layout the scene, run 20 replications for 3600 s with 600 s warmup, and show me the 7-state bottleneck breakdown."

> **2. Compare What-If Scenarios with Statistical Rigor**
> "Using our current model, compare Baseline against (A) adding a third CNC server and (B) reducing changeover time by 40% across 20 Common Random Number replications. Report 95% paired confidence intervals on throughput and mean cycle time."

> **3. Author a Custom Routing Rule in Script Studio**
> "Write a Safe-Mode `HermesAPI` hook function in Script Studio that routes high-priority rush orders (`priority >= 3`) to the fast express lane whenever its queue length is below 5, dry-run validate it, and stage it for my review."
