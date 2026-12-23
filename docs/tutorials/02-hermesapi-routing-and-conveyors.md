# Tutorial 2: Custom Priority Routing, ZPA Control & Live Hot-Swap (`HermesAPI`)

<span class="hermes-badge hermes-badge--mature">Script Studio · HermesAPI</span>
<span class="hermes-badge hermes-badge--community">Estimated Time: ~20 min</span>

Extend a dual-lane fulfillment sorter with embedded **Julia `HermesAPI`** control logic: create a **Shared Script Module**, bind element hooks via the Inspector, emit live **ZPA belt occupancy signals** + **V&V invariant assertions**, and **hot-swap thresholds live mid-run** without restarting simulation time.

## Downloads & Prerequisites

- **Starter Pack:** [t02_routing_starter.scenespec.json](../assets/tutorials/t02_routing_starter.scenespec.json) *(dual-branch topology with no scripts yet)*
- **Completed Reference:** [t02_routing_completed.hermes](../assets/tutorials/t02_routing_completed.hermes) *(portable Project Folder bundle using `Call Function` hooks)* or [t02_routing_completed.scenespec.json](../assets/tutorials/t02_routing_completed.scenespec.json)
- **Recommended Reading:** [Lifecycle Hooks & Custom Logic Guide](../scripting/hooks-guide.md) and [Script Studio & Julia REPL](../studio-guide/script-studio-and-repl.md)

## Control & Routing Architecture

```mermaid
flowchart LR
    SRC["Source_Orders (mean 1.4 s)"] --> QIN["Queue_Intake (Priority)"]
    QIN --> CONV["Conveyor_Main (ZPA cap=10) [on_entry -> conveyor_guard]"]
    CONV --> RTR["Server_Router [on_exit -> adaptive_route(ctx, 6)]"]
    RTR -- "Slot 1 (Standard)" --> QSTD["Queue_Standard"] --> SSTD["Server_Standard"] --> SNK["Sink_Shipped"]
    RTR -- "Slot 2 (VIP or Overflow)" --> QEXP["Queue_Express"] --> SEXP["Server_Express"] --> SNK
    CONV -. "send_signal!(:out_signal, occ/cap) + assert_invariant!" .-> VARS["Live Variable Dock & V&V Dossier"]
```

---

## Step-by-Step Instructions

=== "1. Write the Shared Script Module (`routing_helpers.jl`)"

    1. Open [t02_routing_starter.scenespec.json](../assets/tutorials/t02_routing_starter.scenespec.json) in HERMES Studio.
    2. Click **`Scripts`** in the top-right bar to open **Script Studio**.
    3. Under **Shared Modules**, add a new embedded module named `routing_helpers.jl` (`Import Copy` / embedded inside `.scenespec`) and paste the code below:

    ```julia
    function adaptive_route(ctx, threshold::Real=6)
        prio = attr(ctx, :priority, 0) # (1)
        std_branch = connected_entity(ctx, :out_flow, 1) # (2)
        exp_branch = connected_entity(ctx, :out_flow, 2)
        std_q = queue_length(ctx, std_branch)
        if prio >= 2 || std_q >= threshold # (3)
            route_to!(ctx, exp_branch)
            increment_counter!(ctx, :express_routed)
            return "express_branch"
        end
        route_to!(ctx, std_branch)
        increment_counter!(ctx, :standard_routed)
        return "standard_branch"
    end

    function conveyor_guard(ctx)
        occ = queue_length(ctx) # (4)
        cap = max(1, capacity(ctx))
        ratio = occ / cap
        send_signal!(ctx, :out_signal, ratio) # (5)
        ok = assert_invariant!(ctx, :zpa_capacity_bound, occ <= cap, "Conveyor occupancy $(occ) <= $(cap)") # (6)
        if occ >= Int(round(0.8 * cap))
            increment_counter!(ctx, :belt_high_water)
            record_milestone!(ctx, :belt_high_water; value=ratio, passed=ok, note="ZPA occupancy >= 80%")
        end
    end
    ```

    1. Reads `:priority` from the departing parcel via `HermesAPI.attr`.
    2. Resolves downstream output slot `1` (`Queue_Standard`) and slot `2` (`Queue_Express`) without hardcoding string IDs inside business logic.
    3. Diverts VIP orders (`priority >= 2`) or overflow parcels whenever `Queue_Standard` reaches `threshold` (initially `6`).
    4. Queries current item count inside `Conveyor_Main`.
    5. Emits normalized belt utilization on `:out_signal` for live telemetry and pulse visual effects.
    6. Records a structured runtime V&V assertion (`assert_invariant!`) instead of crashing execution if occupancy fluctuates.

=== "2. Bind `Call Function` Hooks in Inspector & Test with `Dry-Run`"

    Notice how cleanly your code separates **logic** (`routing_helpers.jl`) from **placement**:

    1. Select **`Server_Router`** in **2D** or **Outliner** and open the **`Hooks`** Inspector tab.
       - Expand **`ON_EXIT`**, ensure **Mode** is **`Call Function`** and **`Enable`** is checked, and pick or wrap `adaptive_route(ctx, 6)` inside a function `on_exit_server_router(station, item, sim)` (or click **`+ New Function`** to generate the stub).
    2. Select **`Conveyor_Main`** and open **`Hooks -> ON_ENTRY`**.
       - Bind `on_entry_conveyor_main(station, item, sim)` calling `conveyor_guard(current_ctx())`.
    3. Click **`Dry-Run`** right beside the function selector to execute a mock invocation immediately without waiting for simulation start.
    4. Keep **AST Safe Mode** enabled in Script Studio (`Used by:` displays bound elements automatically) and press **`++ctrl+s++`** (`Apply`) to validate both functions against the Julia bridge.

=== "3. Run & Inspect Live Counters and Signals"

    1. Switch to **`3D`**, click **▶ Run**, and open **`Charts`** plus **`Tools` -> `Live Vars`**.
    2. Observe parcels flowing into `Queue_Standard` while `std_q < 6`, then spilling into `Queue_Express` once `Queue_Standard` hits threshold.
    3. Watch the `:standard_routed` and `:express_routed` counters tick upward in **Live Variable Dock**.

=== "4. Perform a Live Mid-Run Hot-Swap (`++ctrl+s++`)"

    Test changing control policy without interrupting the simulation clock:

    1. While the simulation is actively running (`t > 200 s`), open **Script Studio** (or `Server_Router`'s `on_exit` hook) and tighten the overflow threshold from `6` to `2`:

        ```julia
        adaptive_route(ctx, 2)
        ```

    2. Press **`++ctrl+s++`** inside Script Studio to trigger **Validate & Hot-Swap** (`_recompile_all_hooks!`).
    3. Immediately observe the `Queue_Express` / `Server_Express` branch pick up overflow parcels (`:express_routed` slope jumps sharply in SimPlot / Live Vars) with **zero restart of simulation time `t`**.

---

## Checkpoint Verification Table

| Checkpoint | Expected Behavior | How to Verify |
| :--- | :--- | :--- |
| **AST Safe Mode Validation** | Clean compile with `0` sandbox violations | Script Studio status indicator + **Diagnostics** |
| **Capacity Invariant (`:zpa_capacity_bound`)** | `PASS` throughout full run (`occ <= 10`) | Script Studio / **Verification Dossier Builder** |
| **Express Overflow Routing** | `:express_routed > 0` once `std_q >= threshold` | **Live Variable Dock** (`Tools -> Live Vars`) |
| **Hot-Swap Continuity** | Simulation clock `t` continues uninterrupted across `++ctrl+s++`; Express share rises when `threshold` drops `6 -> 2` | Bottom clock `t` + `Rate` / SimPlot slope change |

*(Compare directly with [t02_routing_completed.hermes](../assets/tutorials/t02_routing_completed.hermes) or [t02_routing_completed.scenespec.json](../assets/tutorials/t02_routing_completed.scenespec.json) anytime.)*

## Challenges to Try Next

1. **Dynamic Belt Speed Throttle:** Modify `conveyor_guard(ctx)` so that when `occ >= 8`, it calls `set_speed!(ctx, self(ctx), 0.9)` and otherwise restores `1.6` m/s, testing accumulation dynamics.
2. **Preemptive VIP Intake Pull:** Replace `Queue_Intake`'s default FIFO behavior or bind an `on_pull` hook on `Server_Router` using `pull_from_port_argmax!(:in_flow, c -> c.priority * 100 + c.wait_time)` to quantify priority wait-time improvement against non-preemptive FIFO.
