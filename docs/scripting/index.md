# `HermesAPI` Scripting & Cookbook

**`HermesScripting`** provides **`HermesAPI`** (**357 domain-specific Julia helpers** organized across six domain modules) so custom routing, material handling, resource dispatch, crowd blocks, CAD zones, live Studio visual FX, custom KPIs, and runtime verification checks stay concise and hot-swappable inside Script Studio.

## Navigation

- **[Lifecycle Hooks & Custom Logic Guide](hooks-guide.md):** Decision matrix (zero-code GUI vs. hooks), `(station, item, sim)` lifecycle, and 10 tested recipes.
- **[Project Folders & Portable `.hermes` Bundles](../studio-guide/project-folders-and-bundles.md):** External `scripts/*.jl` editing, Git workflows, and portable `.hermes` archives.
- **[Execution Model, Hot-Swap & AST Safe Mode](execution-model.md):** Shared Modules vs. Hooks, implicit `ctx` resolution, `++ctrl+s++` live hot-swap, and security sandbox.
- **[25-Recipe Scripting Cookbook](cookbook.md):** 25 tested, AST-Safe-Mode-verified copy-paste Julia recipes across 5 tracks.
- **[Full API Reference (357 Helpers)](api/index.md):** `Essentials` starter spotlight plus full catalog generated directly from `HermesScripting.HELPER_CATALOG`.

## Domain Breakdown

| Domain Symbol | Helpers | Primary Responsibility | Maturity | Reference Page |
| :--- | ---: | :--- | :--- | :--- |
| `:core` | 120 | Entity attributes, clocks, RNG/CRN streams, Weibull/LogNormal/Gamma variates, globals, `SimTable`, counters/tallies, resources, shifts | <span class="hermes-badge hermes-badge--mature">Core</span> | [`core.md`](api/core.md) |
| `:des` | 145 | Dynamic routing (`route_to!`), routing sequences, queue pulls, ZPA conveyors, racks, path networks, transporters, failures, station/sink KPIs | <span class="hermes-badge hermes-badge--mature">V&amp;V Mature</span> | [`des.md`](api/des.md) |
| `:crowd` | 50 | Pedestrian WIP/exits, `waiting_zone` & `snake_queue` queries, Fruin LOS floor heatmaps, CAD zones & blueprints, evacuation triggers, doors & portals | <span class="hermes-badge hermes-badge--mature">V&amp;V Mature</span> | [`crowd.md`](api/crowd.md) |
| `:fluid` | 18 | Smoke extinction, gas temperature sensors, HRR, fan/vent & `ControlNetwork` interlocks | <span class="hermes-badge hermes-badge--experimental">Experimental Preview</span> | [`fluid.md`](api/fluid.md) |
| `:studio_fx` | 22 | Andon beacons, ZPA overlays, custom `.glb` meshes, live floor heatmaps & color lenses, pedestrian trace colors & trails, HUD banners, camera focus | <span class="hermes-badge hermes-badge--community">Studio UI</span> | [`studio_fx.md`](api/studio_fx.md) |
| `:verification` | 2 | Non-fatal runtime invariants (`assert_invariant!`) & milestones (`record_milestone!`) | <span class="hermes-badge hermes-badge--mature">Verification</span> | [`verification.md`](api/verification.md) |

## Annotated Quick Example

```julia
function adaptive_route(ctx, threshold::Real=5)
    qlen = queue_length(ctx) # (1)
    send_signal!(ctx, :out_signal, qlen / max(1, threshold)) # (2)
    assert_invariant!(ctx, :max_queue_bound, qlen <= 50, "Queue length $(qlen) <= 50") # (3)
    if qlen > threshold
        increment_counter!(ctx, :overflow_events)
        route_to_port!(ctx, :out_flow, 2)
    end
end
```

1. Queries the live queue occupancy bound to hook context `ctx`.
2. Publishes a normalized load ratio signal on `:out_signal` for downstream controllers and live gauges.
3. Logs a structured pass/fail invariant check without throwing an unhandled simulation abort, then routes overflow items to port slot 2.
