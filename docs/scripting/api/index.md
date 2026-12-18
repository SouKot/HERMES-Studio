# `HermesAPI` Reference Manual

<span class="hermes-badge hermes-badge--mature">279 Registered Helpers · 6 Domains</span>

This reference is generated automatically from `HermesScripting.HELPER_CATALOG` so signatures, summaries, and examples always match the exact runtime bundled in HERMES Studio.

- **Context Resolution:** Leading `ctx` arguments are optional inside any Script Studio hook; when omitted, HERMES resolves `current_ctx()` automatically.
- **Usage Guides:** See [Execution Model & AST Safe Mode](../execution-model.md) and the [25-Recipe Scripting Cookbook](../cookbook.md).

## Domain Modules

| Domain | Helpers | Status | Categories | Documentation |
| :--- | ---: | :--- | :--- | :--- |
| `:core` | 116 | <span class="hermes-badge hermes-badge--mature">Core · Foundation</span> | `attributes`, `containment`, `globals`, `identity`, `ports`, `random`, `resources`, `shifts`, `tables`, `telemetry` | [Browse `core.md`](core.md) |
| `:des` | 103 | <span class="hermes-badge hermes-badge--mature">DES · V&amp;V Mature</span> | `carrier_cargo`, `control`, `creation`, `events`, `intake`, `kinematics`, `routing`, `server`, `state` | [Browse `des.md`](des.md) |
| `:crowd` | 26 | <span class="hermes-badge hermes-badge--mature">Crowd · V&amp;V Mature</span> | `crowd`, `flow`, `spatial` | [Browse `crowd.md`](crowd.md) |
| `:fluid` | 18 | <span class="hermes-badge hermes-badge--experimental">Experimental Preview</span> | `control_network`, `fluid` | [Browse `fluid.md`](fluid.md) |
| `:studio_fx` | 14 | <span class="hermes-badge hermes-badge--community">Studio UI</span> | `visual_fx`, `visuals` | [Browse `studio_fx.md`](studio_fx.md) |
| `:verification` | 2 | <span class="hermes-badge hermes-badge--mature">Verification</span> | `verification` | [Browse `verification.md`](verification.md) |

*Generated deterministically by `ABM/scripts/export_hermes_api_docs.jl` (`--check` verified in docs QA).*
