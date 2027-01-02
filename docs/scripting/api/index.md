# `HermesAPI` Reference Manual

<span class="hermes-badge hermes-badge--mature">357 Registered Helpers · 6 Domains</span>

This reference is generated automatically from `HermesScripting.HELPER_CATALOG` so signatures, summaries, and examples always match the exact runtime bundled in HERMES Studio.

- **Context Resolution:** Leading `ctx` arguments are optional inside any Script Studio hook; when omitted, HERMES resolves `current_ctx()` automatically.
- **Usage Guides:** See [Lifecycle Hooks & Custom Logic Guide](../hooks-guide.md), [Execution Model & AST Safe Mode](../execution-model.md), and the [25-Recipe Scripting Cookbook](../cookbook.md).

## Essentials Spotlight (`86` Core Functions)

Toggle **`Essentials (~45)`** inside Script Studio's helper drawer to filter to these everyday helpers:

| Helper | Domain | Category | Summary |
| :--- | :--- | :--- | :--- |
| `arrival_time` | [`:core`](core.md) | `attributes` | Time entity entered current station/queue |
| `attr` | [`:core`](core.md) | `attributes` | Read dynamic attribute from entity |
| `has_attr` | [`:core`](core.md) | `attributes` | Check if entity has attribute key |
| `inc_attr!` | [`:core`](core.md) | `attributes` | Increment numeric attribute on entity |
| `priority` | [`:core`](core.md) | `attributes` | Priority level of entity |
| `set_attr!` | [`:core`](core.md) | `attributes` | Write dynamic attribute onto entity or batch of entities |
| `set_priority!` | [`:core`](core.md) | `attributes` | Update priority of entity or batch of entities |
| `wait_time` | [`:core`](core.md) | `attributes` | Elapsed waiting time in current station/queue |
| `get_global` | [`:core`](core.md) | `globals` | Read simulation-wide blackboard value |
| `set_global!` | [`:core`](core.md) | `globals` | Set simulation-wide blackboard value |
| `entities_of_kind` | [`:core`](core.md) | `identity` | All entities of a kind (:conveyor, :server, :queue) |
| `entity_handle` | [`:core`](core.md) | `identity` | Resolve O(1) EntityHandle from name or ID |
| `item` | [`:core`](core.md) | `identity` | Handle of the flowing entity that triggered the hook |
| `item_handle` | [`:core`](core.md) | `identity` | Alias for item() |
| `item_id` | [`:core`](core.md) | `identity` | Numeric ID of the flowing entity |
| `self` | [`:core`](core.md) | `identity` | Handle of the entity owning the hook |
| `self_handle` | [`:core`](core.md) | `identity` | Alias for self() |
| `self_id` | [`:core`](core.md) | `identity` | String ID of the entity owning the hook |
| `connected_entities` | [`:core`](core.md) | `ports` | All peer entities wired to port in slot order [1..N] |
| `connected_entity_argmin` | [`:core`](core.md) | `ports` | Connected entity minimizing score_fn(e) |
| `rand_choice` | [`:core`](core.md) | `random` | Sample element from collection (optionally weighted) |
| `rand_gamma` | [`:core`](core.md) | `random` | Sample Gamma(alpha, theta) variate |
| `rand_lognormal_mean_std` | [`:core`](core.md) | `random` | Sample moment-matched LogNormal with given linear mean and standard deviation |
| `rand_uniform` | [`:core`](core.md) | `random` | Sample Uniform(lo, hi) |
| `rand_weibull` | [`:core`](core.md) | `random` | Sample Weibull(scale, shape) variate |
| `sample_distribution` | [`:core`](core.md) | `random` | Sample from a SceneSpec named distribution dict (constant, exponential, uniform, normal, triangular, erlang, weibull, lognormal, gamma) |
| `sim_time` | [`:core`](core.md) | `random` | Current simulation time [s] |
| `release_resource!` | [`:core`](core.md) | `resources` | Release qty units back to named pool |
| `seize_resource!` | [`:core`](core.md) | `resources` | Attempt non-blocking seize of qty units from named pool |
| `log_event!` | [`:core`](core.md) | `telemetry` | Append timestamped message to simulation event log |
| `crowd_exited` | [`:crowd`](crowd.md) | `crowd` | Cumulative number of pedestrians who have exited the simulation |
| `crowd_wip` | [`:crowd`](crowd.md) | `crowd` | Total number of active pedestrians currently in the simulation |
| `doorway_flow_rate` | [`:crowd`](crowd.md) | `crowd` | Cumulative pedestrian flow rate [ped/s] across an exit_goal or hybrid_gate |
| `release_waiting_zone!` | [`:crowd`](crowd.md) | `crowd` | Imperatively release up to count agents (0 = all) from a waiting_zone |
| `shortest_snake_queue` | [`:crowd`](crowd.md) | `crowd` | ID of the snake_queue with the fewest waiting pedestrians (or all scene queues if omitted) |
| `snake_queue_length` | [`:crowd`](crowd.md) | `crowd` | Current number of pedestrians queued inside a snake_queue |
| `wait_zone_count` | [`:crowd`](crowd.md) | `crowd` | Current number of pedestrians dwelling inside a waiting_zone |
| `wait_zone_los` | [`:crowd`](crowd.md) | `crowd` | Current Fruin (1971) Level of Service bracket ("A".."F") inside a waiting_zone |
| `cad_zone_contains` | [`:crowd`](crowd.md) | `spatial` | Check whether a 2D/3D point lies inside an imported CAD zone or walkable room |
| `floor_heatmap_los` | [`:crowd`](crowd.md) | `spatial` | Live Fruin (1971) Level of Service ("A".."F") sampled at a world point or element center |
| `pause!` | [`:des`](des.md) | `control` | Pause entity or batch of entities |
| `resume!` | [`:des`](des.md) | `control` | Resume paused entity or batch of entities |
| `entity_type` | [`:des`](des.md) | `creation` | Product/Carrier entity_type ID assigned to the active item |
| `schedule_event!` | [`:des`](des.md) | `events` | Schedule a custom event on the FEL |
| `schedule_every!` | [`:des`](des.md) | `events` | Schedule a repeating periodic FEL event |
| `pull_from_port_argmax!` | [`:des`](des.md) | `intake` | Pull waiting item maximizing score_fn across multi-queue input bus |
| `pull_from_port_longest!` | [`:des`](des.md) | `intake` | Pull from upstream queue with largest queue_length |
| `set_speed!` | [`:des`](des.md) | `kinematics` | Set speed [m/s] of conveyor, item, or batch of conveyors |
| `block_path_edge!` | [`:des`](des.md) | `navigation` | Dynamically block an aisle edge so vehicles reroute via A* |
| `shortest_path_distance` | [`:des`](des.md) | `navigation` | Unblocked Dijkstra shortest-path distance [m] on path_network |
| `next_sequence_station` | [`:des`](des.md) | `routing` | Peek the next station ID in item's routing sequence without advancing |
| `route_to!` | [`:des`](des.md) | `routing` | Redirect departing entity to target entity or :exit |
| `route_to_shortest!` | [`:des`](des.md) | `routing` | Route to candidate with shortest queue |
| `routing_sequence` | [`:des`](des.md) | `routing` | Active declarative routing sequence ID assigned to item |
| `sequence_step` | [`:des`](des.md) | `routing` | Current 1-based step index inside item's routing sequence (0 before step 1) |
| `set_routing_sequence!` | [`:des`](des.md) | `routing` | Assign or switch item's active declarative routing sequence and 1-based step cursor |
| `add_setup_time!` | [`:des`](des.md) | `server` | Add sequence-dependent setup/changeover time |
| `capacity` | [`:des`](des.md) | `state` | Maximum buffer capacity of station/queue |
| `entity_type_departures` | [`:des`](des.md) | `state` | Cumulative system exits for a given entity_type |
| `entity_type_mean_sojourn` | [`:des`](des.md) | `state` | Mean end-to-end cycle/sojourn time [s] for a given entity_type |
| `fill_ratio` | [`:des`](des.md) | `state` | Queue occupancy divided by capacity in [0, 1] |
| `free_capacity` | [`:des`](des.md) | `state` | Available room before station/queue is full |
| `in_service` | [`:des`](des.md) | `state` | Number of items currently in service |
| `is_busy` | [`:des`](des.md) | `state` | True if all servers are busy |
| `is_down` | [`:des`](des.md) | `state` | True if station is failed or paused |
| `is_empty` | [`:des`](des.md) | `state` | True if queue and servers are empty |
| `is_full` | [`:des`](des.md) | `state` | True if queue has reached capacity |
| `queue_length` | [`:des`](des.md) | `state` | Current number of items waiting in queue |
| `sink_departures` | [`:des`](des.md) | `state` | Cumulative entity departures exited through a specific named sink |
| `sink_mean_sojourn` | [`:des`](des.md) | `state` | Mean end-to-end sojourn time [s] for entities exited through a named sink |
| `station_mean_queue` | [`:des`](des.md) | `state` | Cumulative time-weighted mean waiting queue length L_q at station |
| `station_mean_wait` | [`:des`](des.md) | `state` | Cumulative mean queue wait time W_q [s] at station |
| `station_wip` | [`:des`](des.md) | `state` | Total work-in-process at station (queue_length + in_service) |
| `utilization` | [`:des`](des.md) | `state` | Instantaneous server utilization in [0, 1] |
| `rack_fill_ratio` | [`:des`](des.md) | `storage` | Occupied fraction [0, 1] of storage rack |
| `rack_occupancy` | [`:des`](des.md) | `storage` | Current number of pallets/items stored in rack |
| `transporter_available` | [`:des`](des.md) | `transporters` | Number of idle parked vehicles in transporter fleet |
| `set_agent_color!` | [`:studio_fx`](studio_fx.md) | `visual_fx` | Override pedestrian or item 2D/3D trace color (:red, :gold, #RRGGBB, or RGB) |
| `set_andon_state!` | [`:studio_fx`](studio_fx.md) | `visual_fx` | Override a station's 3D Andon beacon & status rim (:busy, :idle, :setup, :blocked, :waiting_resource, :failed, :alarm, :off_shift, :auto) |
| `set_crowd_heatmap!` | [`:studio_fx`](studio_fx.md) | `visual_fx` | Switch live 3D floor heatmap overlay (:off, :los, :density, :footfall) |
| `set_custom_mesh!` | [`:studio_fx`](studio_fx.md) | `visual_fx` | Assign a runtime custom .glb/.gltf 3D mesh override on an entity or station |
| `set_hud_banner!` | [`:studio_fx`](studio_fx.md) | `visual_fx` | Display on-screen status banner in the Godot viewport |
| `set_color!` | [`:studio_fx`](studio_fx.md) | `visuals` | Set 3D/2D color override (:red, :green, :gold, or RGB) |
| `set_label!` | [`:studio_fx`](studio_fx.md) | `visuals` | Set floating badge/label text on entity |
| `assert_invariant!` | [`:verification`](verification.md) | `verification` | Record runtime V&V invariant pass/fail check |
| `record_milestone!` | [`:verification`](verification.md) | `verification` | Record timestamped V&V milestone achievement |

## Domain Modules

| Domain | Helpers | Status | Categories | Documentation |
| :--- | ---: | :--- | :--- | :--- |
| `:core` | 120 | <span class="hermes-badge hermes-badge--mature">Core · Foundation</span> | `attributes`, `containment`, `globals`, `identity`, `ports`, `random`, `resources`, `shifts`, `tables`, `telemetry` | [Browse `core.md`](core.md) |
| `:des` | 145 | <span class="hermes-badge hermes-badge--mature">DES · V&amp;V Mature</span> | `carrier_cargo`, `control`, `creation`, `events`, `intake`, `kinematics`, `navigation`, `resources`, `routing`, `server`, `state`, `storage`, `transporters` | [Browse `des.md`](des.md) |
| `:crowd` | 50 | <span class="hermes-badge hermes-badge--mature">Crowd · V&amp;V Mature</span> | `crowd`, `flow`, `spatial` | [Browse `crowd.md`](crowd.md) |
| `:fluid` | 18 | <span class="hermes-badge hermes-badge--experimental">Experimental Preview</span> | `control_network`, `fluid` | [Browse `fluid.md`](fluid.md) |
| `:studio_fx` | 22 | <span class="hermes-badge hermes-badge--community">Studio UI</span> | `visual_fx`, `visuals` | [Browse `studio_fx.md`](studio_fx.md) |
| `:verification` | 2 | <span class="hermes-badge hermes-badge--mature">Verification</span> | `verification` | [Browse `verification.md`](verification.md) |

*Generated deterministically by `ABM/scripts/export_hermes_api_docs.jl` (`--check` verified in docs QA).*
