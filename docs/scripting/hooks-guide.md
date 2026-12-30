# Lifecycle Hooks & Custom Logic Guide

HERMES Studio is designed so most factories, warehouses, and terminals require zero code. When your system needs custom batch sequencing, attribute-driven quality escalation, or custom business KPIs, **Lifecycle Hooks** and **Script Studio** let you extend any element cleanly in Julia without fighting boilerplate.

---

## 1. Do I Need a Hook? (Zero-Code GUI vs. Custom Function)

Before writing a single line of Julia, check whether a built-in GUI control already solves your requirement faster and more clearly:

| Task | Use Zero-Code GUI Instead | When to Write a `Call Function` Hook |
| :--- | :--- | :--- |
| **Branch by probability, round-robin, shortest queue, or utilization** | `Diverter` (`routing_strategy` + `blocked_behavior`) | Multi-condition dispatch combining item attributes, downstream WIP, and resource availability |
| **Sequence-dependent tooling setups** | Server **Rules -> Sequence-Dependent Changeover Matrix** | Setup duration depends continuously on multiple item attributes (weight, temperature, color) |
| **Shift breaks & unplanned breakdowns** | **`Shift Schedule`** + **Rules -> Failure Profiles** (`operating_time`, `cycle_count`) | Condition-based maintenance triggered by custom sensor thresholds or cumulative load |
| **Shared operators or licensed drivers** | **`Resource Pool`** attached on station Process tab or `Transporter` | Dynamic driver/operator skill scoring or custom priority preemption |
| **Simple pass/fail item sorting** | `Diverter` (`attribute_rules`) on `==`, `<`, `>` | Probabilistic defect generation, batch serial SKU tagging, or multi-step rework counters |
| **Station utilization, bottlenecks, Lead Time** | Built-in **SimPlot** & **Run Replications & CIs** | Custom SLA pass/fail counters (`sla_met`), tagged cohort tallies (`vip_cycle_time`), or custom ratios |

!!! tip "Prefer `Diverter` Over `Queue + on_exit` for Standard Routing"
    Attaching an `on_exit` hook to a `Queue` works for custom rules, but has two subtle trade-offs compared to a declarative **`Diverter`**:

    1. **Parallel DES (PDES) compatibility:** Any active zone hook disables PDES (arbitrary user closures cannot be assumed thread-safe across parallel partitions) and falls back to serial execution. Declarative `Diverter` blocks stay 100% PDES-compatible.
    2. **Blocked-retry re-roll bias:** When a downstream station is full, `on_exit` runs again on every retry — so a naive `rand_uniform()` split inside `on_exit` will re-roll and bias traffic toward whichever branch opens first. `Diverter` prevents this automatically with `blocked_behavior = "block_upstream"`, `"reroute_open"`, or `"overflow_port"`.

    See [Queue vs. Diverter (5 Concrete Examples)](../studio-guide/catalog-and-components.md#queue-vs-diverter) for side-by-side comparisons.

---

## 2. How Hooks Work: The `(station, item, sim)` Mental Model

Every discrete-event component emits well-defined lifecycle hooks as items pass through it:

```mermaid
flowchart LR
    ENT["on_entry(station, item, sim)"] --> START["on_service_start(station, item, sim)"]
    START --> DONE["on_service_complete(station, item, sim)"]
    DONE --> EXIT["on_exit(station, item, sim)"]
    PULL["on_pull(station, nothing, sim)"] -. "Custom upstream lane select" .-> START
    TMR["on_event(station, nothing, sim)"] -. "Fired by schedule_every! / schedule_event!" .-> ENT
```

What each argument means in plain English:

- **`station`:** Handle to the block executing the hook (for example, `srv_cnc` or `q_orders`). Pass it to queries like `queue_length(station)` or `in_service(station)`.
- **`item`:** Handle to the moving part, order, pallet, or agent triggering the event (`nothing` on timer events like `on_event`). Use `attr(item, :sku, "A")`, `set_attr!`, and `set_priority!` on it directly.
- **`sim`:** Simulation context holding `sim.time` (current clock in seconds).

### Recommended Authoring Workflow (`Call Function` -> `+ New Function`)

1. Select any element in **2D** or **3D** and open its **Hooks** Inspector tab.
2. Expand the target event (for example, **`ON_ENTRY`** or **`ON_SERVICE_COMPLETE`**).
3. Keep Mode set to **`Call Function`** and **`Enable`** checked, then click **`+ New Function`**.
4. HERMES creates a cleanly documented function stub inside `scripts/hooks.jl` (naming it clearly after the event and element, such as `on_entry_q_orders`) and opens **Script Studio** directly to it.
5. Keep helpers small, check **`Dry-Run`** from the Inspector to verify your function executes safely on mock inputs, and press **`++ctrl+s++`** (`Apply`) to hot-swap changes.

![Script Studio Call Function & Used By References](../assets/studio-guide/13_hooks_call_function_studio.png)

*Script Studio highlighting `scripts/hooks.jl`, `Used by:` element cross-reference chips, clean `(station, item, sim)` documentation comments, and AST Safe Mode `Validate` / `Apply (Ctrl+S)`.*

---

## 3. Ten Tested Hook & Custom KPI Recipes

Every snippet below uses explicit `(station, item, sim)` signatures, complies with **AST Safe Mode**, and is validated automatically in CI against `HermesScripting.HELPER_CATALOG`.

### 1. Cyclic SKU Lot Tagging (`on_entry`)

Attach a repeating `("A", "A", "B", "B", "C", "C")` SKU tag on items arriving at a staging queue so a downstream CNC changeover matrix activates automatically:

```julia
function on_entry_q_staging(station, item, sim)
    seq = inc_global!(:lot_seq) # (1)
    skus = ("A", "A", "B", "B", "C", "C")
    sku = skus[mod1(seq, length(skus))]
    set_attr!(item, :sku, sku) # (2)
    return nothing
end
```

1. Increments a persistent run counter `:lot_seq` (`1, 2, 3, ...`) stored safely in simulation globals.
2. Tags the incoming part with `:sku` so downstream stations can look up setup times without custom code.

### 2. Dynamic VIP Priority Triage (`on_entry`)

Stamp arrival time and escalate 25% of incoming orders to VIP priority `2` inside a Priority Queue:

```julia
function on_entry_q_orders(station, item, sim)
    set_attr!(item, :order_start_t, sim.time) # (1)
    if rand_uniform() < 0.25 # (2)
        set_attr!(item, :vip, true)
        set_priority!(item, 2)
    else
        set_attr!(item, :vip, false)
        set_priority!(item, 1)
    end
    return nothing
end
```

1. Records exact arrival time on the order so downstream completion hooks can measure exact sojourn time.
2. Uses HERMES's deterministic PRNG stream (`rand_uniform()`) so paired replications remain statistically repeatable.

### 3. Conditional Scrap & Rework Flagging (`on_service_complete`)

Flag every 4th finished kit as `:defect = true` so a downstream attribute-rule **Diverter** routes defects cleanly to rework:

```julia
function on_service_complete_qc(station, item, sim)
    insp_n = increment_counter!(:kits_inspected)
    is_def = (mod(insp_n, 4) == 0)
    set_attr!(item, :defect, is_def)
    if is_def
        increment_counter!(:rework_flagged)
    end
    return nothing
end
```

### 4. Dynamic Shortest-Open-Queue Routing (`on_exit`)

Inspect connected output lanes and route items strictly to downstream buffers that still have spare capacity:

```julia
function on_exit_adaptive_branch(station, item, sim)
    targets = connected_entities(station, :out_flow)
    open_targets = filter(e -> free_capacity(e) > 0, targets)
    if !isempty(open_targets)
        route_to_shortest!(open_targets)
    else
        increment_counter!(:all_lanes_full_wait)
    end
    return nothing
end
```

### 5. Priority + Wait-Time Weighted Multi-Port Pull (`on_pull`)

Give aged waiting orders an age boost alongside VIP priority when a server pulls from multiple upstream queues:

```julia
function on_pull_weighted(station, item, sim)
    pulled = pull_from_port_argmax!(:in_flow, c -> priority(c) * 100.0 + wait_time(c))
    if pulled != INVALID_HANDLE
        increment_counter!(:weighted_pulls)
    end
    return nothing
end
```

### 6. Periodic Shift Audit Timer (`on_init` + `on_event`)

Schedule a recurring timer event every `60.0 s` to snapshot live WIP into a custom gauge:

```julia
function on_init_audit_timer(station, item, sim)
    schedule_every!(self(), :audit_tick, 60.0)
    return nothing
end

function on_event_audit_sample(station, item, sim)
    if event_tag() == :audit_tick
        set_gauge!(:sampled_wip, Float64(queue_length(:q_orders)))
        increment_counter!(:audit_ticks)
    end
    return nothing
end
```

### 7. Detector Alarm Broadcast (`on_trip`)

React immediately when a virtual smoke or jam detector trips by opening an unlatchable gate and recording a timestamped milestone:

```julia
function on_trip_alarm_gate(station, item, sim)
    increment_counter!(:detector_trips)
    record_milestone!(:alarm_triggered; value=sim.time, passed=true, note="Detector trip handled")
    log_event!("[ALARM] Detector tripped at t=$(round(sim.time; digits=1))s")
    return nothing
end
```

### 8. Custom Business & SLA KPIs for Replications (`on_service_complete`)

Track SLA pass/fail counters, overall cycle-time tally, VIP subset tally, and live WIP gauge. HERMES automatically discovers all `counter.*`, `tally.*`, `gauge.*`, and `global.*` keys inside **`Tools -> Run Replications & CIs`** and **`Select KPIs...`**:

```julia
function on_complete_sla_kpis(station, item, sim)
    cycle_t = max(0.0, sim.time - attr(item, :order_start_t, sim.time))
    record_tally!(:order_cycle_time, cycle_t) # (1)
    if cycle_t <= 8.0
        increment_counter!(:sla_met) # (2)
    else
        increment_counter!(:sla_missed)
    end
    if attr(item, :vip, false)
        record_tally!(:vip_cycle_time, cycle_t)
    end
    set_gauge!(:live_wip, Float64(queue_length(:q_orders) + in_service(station))) # (3)
    return nothing
end
```

1. Appears in **Run Replications & CIs** under **`tally.order_cycle_time`** with Student-$t$ 95% confidence bounds.
2. Appears as **`counter.sla_met`** and **`counter.sla_missed`** across replications and CSV exports.
3. Appears as **`gauge.live_wip`** (post-warmup snapshot).

### 9. Dynamic Conveyor Speed Control Under Congestion (`on_entry`)

Slow an accumulating belt when occupancy reaches `80%` of capacity and emit a normalized signal for live telemetry scopes:

```julia
function on_entry_conveyor_throttle(station, item, sim)
    occ = queue_length(station)
    cap = max(1, capacity(station))
    ratio = occ / cap
    send_signal!(:out_signal, ratio)
    set_speed!(station, ratio >= 0.8 ? 0.9 : 1.6)
    return nothing
end
```

### 10. Debugging Hooks Live with `println`, `log_event!` & `Dry-Run`

Send structured traces directly to **Live Vars & Logs** and the **Console** while guarding assertions cleanly without halting long runs:

```julia
function on_entry_debug_trace(station, item, sim)
    n = inc_global!(:trace_seen)
    sku = attr(item, :sku, "UNKNOWN")
    assert_invariant!(:valid_sku, sku != "UNKNOWN", "Item SKU must be tagged before station")
    if mod(n, 25) == 1
        println("[TRACE] Item #", n, " sku=", sku, " t=", round(sim.time; digits=1))
        log_event!("[TRACE] Sampled item #$(n) ($(sku))")
    end
    return nothing
end
```

!!! tip "Where Do `println(...)` and `log_event!(...)` Appear?"
    - **`println(...)`:** Prints immediately to the bottom **Live Vars & Logs** drawer inside Studio (and standard output when launched from terminal). Keep print statements throttled (e.g. `if mod(n, 25) == 1`) so multi-seed runs stay fast.
    - **`log_event!(...)`:** Logs structured, timestamped simulation milestones visible in **Live Vars & Logs** and Verification reports.
    - **`Dry-Run` (Hooks Inspector tab):** Tests your bound Julia function immediately on the live worker bridge with mock entity arguments without running the full clock.

---

## 4. AST Safe Mode vs. Trusted Local Mode

Shared scenes run in **AST Safe Mode** by default inside `UserModelModule`:

| Capability | AST Safe Mode *(Default)* | Trusted Local Mode *(Opt-In Toggle)* |
| :--- | :--- | :--- |
| **All `HermesAPI` helpers (`310`), loops, structs, Base math** | Allowed | Allowed |
| **`rand_uniform()`, deterministic CRN streams** | Allowed | Allowed |
| **`println`, `log_event!`, counters, gauges, tallies** | Allowed | Allowed |
| **Arbitrary OS `run(...)`, file I/O (`open`, `write`, `rm`), `eval`, `ccall`** | Blocked (flagged live by Validate) | Allowed for trusted local scripts only |

Keep **AST Safe Mode** enabled for every public, team, or student model so `.scenespec.json` and `.hermes` bundles remain safe to open anywhere. Read [Execution Model](execution-model.md) next for module compilation internals, or practice end-to-end in [Tutorial 8: Project Folders & Custom SLA KPIs](../tutorials/08-project-folders-hooks-custom-kpis.md).
