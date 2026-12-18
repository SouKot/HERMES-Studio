# `HermesAPI` Scripting Cookbook (25 Recipes)

Every recipe below is verified against `HermesScripting.HELPER_CATALOG` and complies with **AST Safe Mode** (`UserModelModule`). Copy any snippet directly into an **Element Hook**, **Model Hook**, or **Shared Script Module** inside **Script Studio**.

---

## Track 1 — DES Routing & Queueing

### 1. Priority & Attribute Express Routing

Bind to `on_exit` on a splitter or router station to divert high-priority items down output port slot `2`:

```julia
prio = attr(ctx, :priority, 0)
if prio >= 2
    route_to!(ctx, connected_entity(ctx, :out_flow, 2))
    increment_counter!(ctx, :express_routed)
end
```

### 2. VIP Preemptive Multi-Queue Pull

Bind to `on_pull` on a multi-input server to pull the first upstream item tagged `:grade == "VIP"`, falling back to round-robin if none wait:

```julia
vip = pull_from_port_where!(ctx, :in_flow, c -> attr(ctx, c, :grade, "") == "VIP")
if vip == INVALID_HANDLE
    pull_from_port_round_robin!(ctx, :in_flow)
end
```

### 3. Shortest-Queue Open-Capacity Load Balancing

Bind to `on_exit` to dispatch items only among downstream queues that still have free capacity, choosing the shortest buffer:

```julia
open_targets = filter(e -> free_capacity(ctx, e) > 0, connected_entities(ctx, :out_flow))
if !isempty(open_targets)
    route_to_shortest!(ctx, open_targets)
end
```

### 4. Earliest Due Date / Slack Pull

Bind to `on_pull` when upstream queues feed heterogeneous due dates and you want EDD dispatching across all connected lanes:

```julia
chosen = pull_from_port_argmin!(ctx, :in_flow, c -> due_date(ctx, c))
if chosen != INVALID_HANDLE
    record_tally!(ctx, :pull_slack, slack(ctx, chosen))
end
```

### 5. Batching & Unbatching Workcell

Accumulate 4 parts into a tray on arrival (`on_entry`), or release finished children on exit (`on_exit`) to slot `1`:

```julia
if queue_length(ctx) >= 4
    batch_entities!(ctx, 4; batch_attr="tray_count")
    unbatch_entity!(ctx, connected_entity(ctx, :out_flow, 1))
end
```

---

## Track 2 — Material Handling & ZPA Conveyors

### 6. ZPA Accumulation Backpressure Signal

Bind to `on_entry` on an accumulating conveyor to drive an upstream gate or downstream indicator via `:out_signal`:

```julia
occ = queue_length(ctx)
cap = max(1, capacity(ctx))
send_signal!(ctx, :out_signal, occ / cap)
if occ >= cap - 1
    log_event!(ctx, "Conveyor near full capacity (occ=$(occ)/$(cap))")
end
```

### 7. Dynamic Conveyor Speed Throttling

Reduce belt speed automatically when buffer occupancy exceeds a high-water mark, restoring nominal speed once pressure clears:

```julia
occ = queue_length(ctx)
target_speed = occ >= 8 ? 0.8 : 1.6
set_speed!(ctx, self(ctx), target_speed)
```

### 8. Round-Robin Multi-Lane Merge Pull

Arbitrate fairly across converging conveyor spurs bound to `:in_flow` while logging total merged throughput:

```julia
pulled = pull_from_port_round_robin!(ctx, :in_flow)
if pulled != INVALID_HANDLE
    increment_counter!(ctx, :merge_count)
    record_metric!(ctx, :merge_queue_wip, queue_length(ctx))
end
```

### 9. Sequence-Dependent Setup / Changeover Time

Bind to `on_service_start` on a packaging machine to add `4.0 s` tooling changeover time whenever the product `:family` changes:

```julia
cur_fam = str_attr(ctx, :family, "A")
prev_fam = last_processed_attr(ctx, :family, cur_fam)
if cur_fam != prev_fam
    add_setup_time!(ctx, 4.0)
    increment_counter!(ctx, :changeovers)
end
```

### 10. Periodic Telemetry Gauge & Tally

Bind to model `on_init` to register a periodic 5-second sampling timer that feeds gauges and wait-time statistics cleanly:

```julia
schedule_every!(ctx, self(ctx), :sample_kpis, 5.0)
if event_tag(ctx) == :sample_kpis
    set_gauge!(ctx, :main_belt_speed, speed(ctx))
    record_tally!(ctx, :station_wait, wait_time(ctx))
end
```

---

## Track 3 — Resources, Shifts, Failures & Data Tables

### 11. Shared Operator Resource Pool Guard

Seize a technician from shared pool `:operators` before processing, falling back gracefully if all operators are busy:

```julia
define_resource!(ctx, :operators, 2)
if resource_available(ctx, :operators) > 0 && seize_resource!(ctx, :operators, 1)
    increment_counter!(ctx, :ops_seized)
else
    log_event!(ctx, "All operators currently busy")
end
```

### 12. Shift-Calendar Pause & Resume

Define a repeating 8-hour day shift inside a 24-hour cycle and pause the station automatically outside active hours:

```julia
define_shift!(ctx, :day_shift, [(0.0, 28800.0)]; cycle_length=86400.0)
if !is_shift_active(ctx, :day_shift)
    pause!(ctx)
else
    resume!(ctx)
end
```

### 13. Condition-Based Breakdown & Scheduled Repair

Track wear cycles per processed item and trigger a controlled 20-second maintenance repair cycle every 500 parts:

```julia
cycles = inc_attr!(ctx, self(ctx), :wear_cycles, 1)
if cycles >= 500
    set_attr!(ctx, self(ctx), :wear_cycles, 0)
    trigger_failure!(ctx, 20.0)
    after!(c -> trigger_repair!(c), ctx, 20.0)
end
```

### 14. Live Schedule Table Lookup & Status Update

Inspect upcoming arrivals in a `SimTable` (`"Flight_Timetable"`) and mark a flight status `"BOARDING"` when processed:

```julia
row = table_lookup(ctx, "Flight_Timetable", str_attr(ctx, :flight_id, "FL101"))
if row !== nothing
    table_set!(ctx, "Flight_Timetable", row[:flight_id], :status, "BOARDING")
end
upcoming = upcoming_schedule(ctx, "Flight_Timetable", 120.0)
set_gauge!(ctx, :upcoming_flights, length(upcoming))
```

### 15. Deterministic Common Random Numbers (CRN) Service Sampling

Bind to `on_service_start` to sample service duration from a dedicated Erlang-$k$ CRN stream so A/B runs remain variance-reduced:

```julia
stream = rng_stream(ctx, :qa_cell)
dur = rand_erlang(ctx, 3, 6.0; stream=stream)
set_service_time!(ctx, dur)
```

---

## Track 4 — Crowd, Evacuation & Multi-Paradigm Coupling

### 16. Threshold Evacuation Broadcast

Trigger concourse-wide evacuation and redirect agents toward `"Exit_North"` with a viewport banner when temperature crosses threshold:

```julia
temp = fluid_temperature(ctx)
if temp >= 333.15
    trigger_evacuation!(ctx, "Concourse_B"; exit="Exit_North")
    set_agent_goal!(ctx, "Exit_North")
    set_hud_banner!(ctx, "EVACUATION ACTIVE (T=$(round(temp; digits=1)) K)"; severity=:danger)
end
```

### 17. Congestion-Triggered Hybrid Gate Unlatch

Monitor crowd density in `"Concourse_B"` and unlatch an emergency `hybrid_gate` when occupant density enters high-congestion LOS:

```julia
rho = crowd_density(ctx, "Concourse_B")
if rho >= 1.5
    unlatch_gate!(ctx, "Gate_B4")
    set_global!(ctx, :gate_unlatched, true)
else
    latch_gate!(ctx, "Gate_B4")
    set_global!(ctx, :gate_unlatched, false)
end
```

### 18. Baggage-to-Passenger Token Matching

Pair discrete checked bags arriving on a DES carousel with pedestrian owners waiting in reclaim hall using token keys:

```julia
bag_tag = str_attr(ctx, :pax_tag, "")
if !isempty(bag_tag)
    bind_token!(ctx, item(ctx), bag_tag)
    manifest_enqueue!(ctx, :bags, binding_key(ctx), sim_time(ctx) + 10.0)
    matched = pull_matching_token!(ctx, self(ctx), bag_tag)
    if matched != INVALID_HANDLE
        increment_counter!(ctx, :bags_matched)
    end
end
```

### 19. VIP Crowd Queue Bypass

Inspect an `AgentBlackboard` flag on approaching passengers to expedite wheelchair / priority assistance out of stanchion queues:

```julia
if !agent_flag(ctx, :priority_checked)
    set_agent_flag!(ctx, :priority_checked, true)
    if attr(ctx, :assistance, false)
        release_from_queue!(ctx)
        set_agent_speed!(ctx, 1.45)
    end
end
```

### 20. Smoke Tenability Visual Feedback

Color agents dynamically and surface a 3D status bubble if an evacuee enters dense smoke or accumulates toxic dose:

```julia
if agent_in_smoke(ctx) || agent_fed(ctx) > 0.05
    set_agent_color!(ctx, :red)
    show_agent_bubble!(ctx, "Low visibility"; duration=2.0)
end
```

---

## Track 5 — Verification, Studio FX & Experimental Fire Interlocks

### 21. Runtime V&V Invariant & Milestone Assertion

Record continuous pass/fail verification assertions and timestamped clearance milestones directly for the Verification Dossier Builder:

```julia
qlen = queue_length(ctx)
ok = assert_invariant!(ctx, :max_queue_bound, qlen <= 50, "Queue $(qlen) <= 50")
if !ok
    record_milestone!(ctx, :queue_limit_breached; value=sim_time(ctx), passed=false, note="Buffer overflow")
end
```

### 22. Emergency Beacon & 3D Camera Focus

Draw immediate operator attention in 3D when a critical fault or alarm triggers:

```julia
highlight!(ctx, self(ctx), :gold; duration=3.0)
flash_alarm_beacon!(ctx, "Concourse_B"; color=:red, duration=5.0)
focus_camera_on!(ctx, "Exit_North"; zoom=1.5)
```

### 23. Port Event Pulse & Floating Entity Badge

Emit an animated wire event pulse (`emit_port_event!`) and update an item's 3D floating label based on an incoming signal:

```julia
tripped = read_signal(ctx, :in_signal, false)
if tripped
    emit_port_event!(ctx, :out_event, :rework_trip; payload=item_id(ctx))
    set_label!(ctx, "REWORK")
end
```

### 24. Smoke Obscuration Exhaust-Fan Interlock *(Experimental Preview)*

!!! warning "Experimental Preview (`SimFluid`)"
    CFD detector and mechanical vent helpers use `SimFluid` preview kernels in `v0.1.0-beta`. Validate against engineering standards before regulatory fire-safety use.

```julia
if detector_tripped(ctx, "Detector_1") || smoke_extinction(ctx) >= 0.08
    open_vent!(ctx, "Exhaust_Fan_1")
    set_vent_flow!(ctx, "Exhaust_Fan_1", 18.0)
    toggle_fluid_slice!(ctx, "FluidDomain"; axis=:z, pos=1.8, enabled=true)
end
```

### 25. Reusable Parametric Shared Module Skeleton

Place inside a Shared Script Module (`Import Copy` / `embedded`) and bind multiple splitter stations cleanly via the Inspector **Hooks** tab:

```julia
function adaptive_route(ctx, threshold::Real=5)
    qlen = queue_length(ctx)
    send_signal!(ctx, :out_signal, qlen / max(1, threshold))
    if qlen > threshold
        increment_counter!(ctx, :overflow_events)
        route_to_port!(ctx, :out_flow, 2)
        return "overflow_branch"
    end
    route_to_port!(ctx, :out_flow, 1)
    return "primary_branch"
end
```
