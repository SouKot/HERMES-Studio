# Execution Model, Hot-Swap & AST Safe Mode

HERMES executes user Julia scripts inside an isolated per-model module (**`UserModelModule`**) with deterministic hook contexts, live mid-run recompilation, and a two-layer security sandbox.

## 1. Three-Tier Scripting Architecture

1. **Shared Script Modules (`scripts` in `.scenespec`):**
   - Reusable Julia helper functions stored directly inside `UserModelModule` and callable from any hook in the scene.
   - **`Import Copy` (`embedded`):** Bundles module source inside the `.scenespec` JSON so shared files remain self-contained.
   - **`Link Reference` (`linked`):** Links to a shared library source file for teams maintaining common routing/control policies across models.
2. **Element & Crowd Lifecycle Hooks:**
   - **DES Element Hooks:** `on_entry`, `on_service_start`, `on_service_complete`, `on_exit`, `on_pull`, `on_event`.
   - **Crowd Zone/Portal Hooks:** `on_enter`, `on_exit`.
   - **Model Lifecycle Hooks:** `on_init`, `on_step`, `on_end`.
3. **Flow Guards & Actions:**
   - Compact predicates and signal actions bound directly to transitions inside **Flow** graphs and `ControlNetwork` interlocks.

## 2. Implicit `ctx` & Target Defaults

Every helper in `HermesAPI` accepts an optional leading `ctx::HookContext` argument (omitting `ctx` automatically resolves `current_ctx()` via task-local storage):

- **Explicit style (recommended inside Shared Modules):** `qlen = queue_length(ctx)` / `route_to!(ctx, branch)`
- **Compact hook style (inside inline element hooks):** `qlen = queue_length()` / `route_to!(branch)`

Default targets when omitted:
- **Station / Structural helpers** (`queue_length()`, `capacity()`, `utilization()`, `send_signal!()`): default to **`self()`** (the station, conveyor, or queue owning the hook).
- **Flowing-item / Crowd / Attribute helpers** (`attr()`, `set_attr!()`, `priority()`, `agent_speed()`, `route_to!()`): default to **`item()`** (the entity or pedestrian traversing the hook).

## 3. Live Mid-Run Hot-Swap (`++ctrl+s++`)

When you edit a Shared Script Module or hook in **Script Studio** and press **`++ctrl+s++`** (or click **Validate & Apply**):

1. HERMES parses the modified Julia AST and runs AST Safe Mode checks.
2. The bridge recompiles active hooks live inside `UserModelModule` (`_recompile_all_hooks!`).
3. New arrivals and subsequent events immediately pick up your updated policy **without resetting the simulation clock `t`**.

## 4. Two-Layer AST Safe Mode

Because `.scenespec` files are easy to share across teams and GitHub Issues, Script Studio protects your workstation with a static AST validator before compiling user scripts:

| Security Layer | When Enforced | What Is Blocked |
| :--- | :--- | :--- |
| **Layer A — Reflection & Engine Firewall** | **Always enforced** | Runtime reflection (`eval`, `include`, `include_string`, `getfield`, `setfield!`, `methods`, `code_lowered`), `@eval` / `@ccall`, raw C/LLVM calls (`ccall`, `llvmcall`, `dlopen`, `unsafe_load`), and direct access to internal engine modules (`Base`, `Core`, `Main`, `GodotBridge`, etc.) |
| **Layer B — Host I/O Sandbox** | **On by default** *(Safe Mode)* | Subprocesses (`run`, `pipeline`, `@cmd`), host filesystem I/O (`open`, `read`, `write`, `rm`, `mv`, `cp`, `mkdir`, `cd`), and networking (`download`, `Sockets`, `Downloads`) |

!!! info "When Should You Disable Safe Mode?"
    Keep **AST Safe Mode** enabled by default (including all 25 recipes in the [Scripting Cookbook](cookbook.md)). Disable Safe Mode in Script Studio **only** for trusted local models that explicitly need host file I/O. Layer A reflection/C-ABI protections stay active even when Safe Mode is unchecked.

## 5. Migrating from `SimViz` to `HermesAPI`

Legacy scripts written with the older `SimViz.` prefix continue to work without errors via the internal compatibility alias (`const SimViz = HermesAPI`), while Script Studio displays a non-blocking deprecation hint recommending `HermesAPI` or direct calls:

=== "Recommended (`HermesAPI`)"

    ```julia
    # Direct helper calls (inside Script Studio hooks / Shared Modules)
    q = queue_length()
    send_signal!(:out_signal, q >= 8)

    # Or explicit namespace qualification:
    HermesAPI.increment_counter!(:express_routed)
    ```

=== "Deprecated (`SimViz`)"

    ```julia
    # Triggers non-blocking Script Studio deprecation warning:
    q = SimViz.queue_length()
    SimViz.send_signal!(:out_signal, q >= 8)
    ```

Next: explore tested copy-paste patterns in the [25-Recipe Scripting Cookbook](cookbook.md) or browse all 279 helpers in the [API Reference](api/index.md).
