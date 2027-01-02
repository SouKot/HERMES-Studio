# Script Studio & Embedded Julia REPL

Click **`Scripts`** in the top-right toolbar (or click **Edit in Script Studio** inside any element's **Hooks** Inspector tab) to open **Script Studio** — HERMES Studio's embedded Julia domain IDE powered by **`HermesAPI`** (`HermesScripting`).

## 1. Three-Tier Scripting Architecture

HERMES separates reusable code from element bindings so models stay modular and maintainable:

1. **Shared Script Modules (`Module Functions`):** Store reusable, parameterized Julia functions inside named modules (`UserModelModule`). Supports two sharing modes across scenes:
   - **`Import Copy`:** Copies the module verbatim into the `.scenespec` so the file stays 100% self-contained when shared.
   - **`Link Reference`:** Links to a shared library definition for multi-model teams.
2. **Element Lifecycle & Event Hooks:** Bind `on_entry`, `on_service_start`, `on_service_complete`, `on_exit`, `on_pull`, `on_event` (plus model-level `on_init` / `on_step` / `on_end`) on any component to either a **Shared Module Function** (via dropdown in the **Hooks** Inspector tab) or an inline hook block.
3. **Flow Guards & Actions:** Lightweight boolean predicates or signal actions attached to connections and **Flow** view transitions.

## 2. IDE Productivity Features

![HERMES Script Studio IDE & HermesAPI](../assets/studio-guide/06_script_studio_ide.png)

*Script Studio displaying the Script Explorer tree, syntax-highlighted Julia editor (`HermesAPI`), AST Safe Mode validation, `REPL` drawer toggle, and `Ctrl+S` live hot-swap trigger.*

- **Light/Dark Julia Syntax Highlighting & Font Size:** Follows Studio **ThemeManager** cleanly across Light and Dark palettes, with an inline monospace font-size control in the toolbar.
- **Explorer Highlighting & `Used by:` Cross-References:** Jumping via Inspector **`Hooks -> + New Function`** or **`Def`** selects the exact `scripts/*.jl` file in the Explorer tree, scrolls directly to the function definition, and lists every element currently bound to it under `Used by:`.
- **Two-Layer Context Autocomplete & `Essentials (~45)` Filter:** Toggle **`Essentials (~45)`** inside the right **Helpers** drawer to filter down to everyday `HermesAPI` helpers, or search the full catalog with 150 ms live autocomplete across helper signatures and Scene Element IDs.
- **Structured Function Header Comments:** Functions created with **`+ New Function`** include plain-English parameter comments for `(station, item, sim)` plus tips on `println` and `log_event!`.
- **13 Curated Snippet Templates:** Insert ready-to-adapt, CI-verified templates covering DES priority routing, routing sequences & custom `.glb` meshes, Andon & ZPA overlays, shortest serpentine queue & floor heatmap triggers, waiting-zone batch release, CAD restricted-zone tracing (`set_agent_color!` / `show_agent_path!`), evacuation broadcasts, CFD interlocks, resource pools, and V&V invariants in one click.
- **Live 2D/3D Visual FX Hooks:** Scripts can directly drive Studio's live visual diagnostics mid-run using `set_agent_color!`, `clear_agent_color!`, `show_agent_path!`, `set_crowd_heatmap!`, `set_crowd_color_lens!`, `set_andon_state!`, `set_conveyor_zpa_overlay!`, and `set_custom_mesh!`.

![Call Function Binding & Used By Cross-References](../assets/studio-guide/13_hooks_call_function_studio.png)

*Opening a bound hook function in Script Studio highlights its module file in the Explorer tree, displays all `Used by:` bound elements, and shows inline parameter guidance.*

See [Lifecycle Hooks & Custom Logic Guide](../scripting/hooks-guide.md) for a decision matrix and 10 tested recipes.

## 3. Server Validate & Live Hot-Swap (`++ctrl+s++`)

You do **not** need to stop or restart a long-running simulation to refine custom routing or PLC logic:

1. Edit any hook or Shared Module function in **Script Studio**.
2. Press **`++ctrl+s++`** (or click **Validate & Apply**).
3. HERMES validates the Julia AST via the IPC bridge and recompiles all active hooks live in memory without resetting the simulation clock `t`.
4. If a syntax or runtime error occurs, the Studio surfaces the exact diagnostic line cleanly without crashing the engine.

## 4. AST Safe Mode & Embedded Julia REPL

- **AST Safe Mode (On by Default):** All user scripts execute inside an isolated `UserModelModule` governed by an AST allowlist/sandbox (blocking unsafe OS shell/filesystem/eval primitives in `.scenespec` models downloaded from the web).
  - Keep **AST Safe Mode** enabled for shared or untrusted scenes; disable it only for trusted local models that explicitly require extra Julia stdlib calls.
- **Interactive Julia REPL:** Use the bottom REPL pane in **Script Studio** to evaluate quick expressions, inspect active module functions, and query live simulation metrics interactively under `UserModelModule`.

Dive into all 357 helper functions and 25 recipes in [HermesAPI Scripting & Cookbook](../scripting/index.md).
