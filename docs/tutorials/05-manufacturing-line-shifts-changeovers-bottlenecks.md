# Tutorial 5: Manufacturing Line — Shifts, Changeovers & 7-State Bottlenecks

<span class="hermes-badge hermes-badge--mature">Hybrid GUI + Script Studio · V2.2a</span>
<span class="hermes-badge hermes-badge--community">Estimated Time: ~25 min</span>

Real production lines rarely run uninterrupted. Shifts pause for breaks, CNC spindles wear down based on actual cutting hours, SKU changes force fixture setups, and tight buffers make fast upstream machines look idle when they are actually blocked. In this tutorial you will build a complete 4-stage manufacturing line cleanly in HERMES Studio, diagnose its true constraint with SimPlot's **7-State Bottleneck Breakdown**, and verify uncertainty across replications.

## What You Will Learn

- **Domain & Theory:** 7-state station decomposition (`Working`, `Setup`, `Wait Resource`, `Starved`, `Blocked`, `Failed`, `Off-Shift`), operating-time vs. cycle-count breakdown clocks, `preempt_resume` vs. `finish_current`, and active-period bottleneck detection[^roser2002][^hopp2011].
- **HERMES Studio & Script Studio:** Adding a `Shift Schedule`, configuring generalized Failure Profiles and a Sequence-Dependent Changeover Matrix, creating `Call Function` hooks via **`+ New Function`**, testing with **`Dry-Run`**, and reading SimPlot 7-state stacked bars.

## Downloads & Prerequisites

- **Starter Pack:** [t05_line_starter.scenespec.json](../assets/tutorials/t05_line_starter.scenespec.json) *(physical line flow with stub `hooks.jl`)*
- **Completed Reference:** [t05_line_completed.hermes](../assets/tutorials/t05_line_completed.hermes) *(also pre-installed under **Examples -> CNC & Assembly Bottleneck Analysis (V2.2a)**)*
- **Helpful Reading:** [Bottlenecks, Failures & Changeovers](../concepts/bottlenecks-failures-and-changeovers.md) and [Lifecycle Hooks Guide](../scripting/hooks-guide.md)

## Cell Topology

```mermaid
flowchart LR
    SH["Factory Shift Schedule (120s cycle: 50s Work / 20s Break / 50s Work)"] -.-> SRC
    SH -.-> CNC
    SH -.-> ASM
    SH -.-> PCK
    SRC["src_infeed (Const 1.5 s)"] --> QST["q_staging (cap 60) [on_entry -> Tag SKU A/B/C]"]
    QST --> CNC["srv_cnc (1.0 s + Changeovers + Operating Wear)"]
    CNC --> QW["q_wip12 (Tight WIP cap 1)"]
    QW --> ASM["srv_assembly (4.8 s + Cycle Tip Change) [on_service_complete -> KPI Log]"]
    ASM --> PCK["srv_pack (1.2 s)"]
    PCK --> SNK["snk_ship"]
```

![Tutorial 5 Manufacturing Line Shifts & Changeover Matrix](../assets/tutorials/t05_01_line_shifts_changeovers.png)

*Selecting `srv_cnc` displays `operating_time` spindle wear (`preempt_resume`, pause during off-shift) alongside the Sequence-Dependent Changeover Matrix.*

---

## Step-by-Step Build & Script Studio Workflow

=== "1. Open Starter & Add Factory Shift Schedule"

    1. Open [t05_line_starter.scenespec.json](../assets/tutorials/t05_line_starter.scenespec.json) via **File -> Open Scene...** (`++ctrl+o++`).
    2. From **Catalog -> Data & Schedules**, drag **`Shift Schedule`** above `src_infeed` (`X = 1.0, Y = 5.2`) and press **`++f2++`** to rename its ID to `sched_factory` (`Factory Day/Swing Shift Calendar`).
    3. In the **Process** Inspector tab of `sched_factory`, set:
       - `Cycle Length`: `120.0 s`, `Shift End Policy`: `Preempt & Resume Next Shift` (`preempt_resume`)
       - Window 1: `Day Shift` (`Work`, `0 -> 50 s`, `Scale = 1.0`)
       - Window 2: `Meal Break` (`Break`, `50 -> 70 s`, `Scale = 0.0`)
       - Window 3: `Swing Shift` (`Work`, `70 -> 120 s`, `Scale = 1.0`)
    4. Select `src_infeed`, `srv_cnc`, `srv_assembly`, and `srv_pack` one by one and assign `Shift Schedule` = `sched_factory` in their **Process** tabs.

=== "2. Configure Generalized Failures & Changeover Matrix"

    1. Select **`srv_cnc`** and open its **Rules** Inspector tab:
       - **Failure Profiles -> `+ Add Failure Mode`**: name `spindle_wear`, `Clock = operating_time` (wear accrues only while cutting!), `TTF Dist = Constant (18.0 s)`, `TTR Dist = Constant (5.0 s)`, `Interrupt = preempt_resume`, check **`Pause wear during off-shift`**.
       - **Sequence-Dependent Changeover Matrix**: set `Attribute Key = sku`, check **`Charge setup on first part`**, and add rows:
         - `__init__ -> A`: `2.0 s`
         - `A -> B`: `2.5 s`
         - `B -> C`: `3.0 s`
         - `C -> A`: `2.0 s`
         - `* -> *`: `2.0 s`
    2. Select **`q_wip12`** and tighten `Capacity` from `20` down to `1` so any slowdown at `srv_assembly` propagates realistic blocking back onto `srv_cnc`.
    3. Select **`srv_assembly`** and open **Rules -> Failure Profiles -> `+ Add Failure Mode`**: name `tip_replace`, `Clock = cycle_count` (triggers every `5` completed assemblies), `TTF = Constant (5.0)`, `TTR = Constant (5.0 s)`, `Interrupt = finish_current`.

=== "3. Scripting in Script Studio (`hooks.jl`)"

    Why use hooks here instead of built-in GUI fields? Because each incoming blank needs a repeating two-piece batch tag `("A", "A", "B", "B", "C", "C")` to drive `srv_cnc`'s changeover matrix, and we want live milestone alerts whenever `srv_assembly` updates its failure percentage.

    1. Select **`q_staging`** -> open the **`Hooks`** Inspector tab -> expand **`ON_ENTRY`**. Keep **`Call Function`** selected and **`Enable`** checked, then click **`+ New Function`**.
    2. Script Studio highlights `hooks.jl` and opens your stub. Replace its body with `on_entry_q_staging`:

    ```julia
    function on_entry_q_staging(station, item, sim)
        seq = inc_global!(:lot_seq) # (1)
        skus = ("A", "A", "B", "B", "C", "C")
        sku = skus[mod1(seq, length(skus))]
        set_attr!(item, :sku, sku) # (2)
        if mod(seq, 6) == 1
            log_event!("[LOT_SKU] Batch #$(seq) tagged $(sku) during $(shift_label(:sched_factory)) at t=$(round(sim.time; digits=1))s") # (3)
        end
        return nothing
    end
    ```

    1. Advances global part counter `:lot_seq` by 1 cleanly across the run.
    2. Attaches `:sku` onto the part so `srv_cnc`'s Changeover Matrix automatically matches `__init__ -> A`, `A -> B`, `B -> C`, `C -> A`.
    3. Logs once per 6-part cycle into **Live Vars & Logs** with the active shift label (`shift_label(:sched_factory)`).

    3. Select **`srv_assembly`** -> **`Hooks -> ON_SERVICE_COMPLETE`** -> click **`+ New Function`** and enter `on_service_complete_srv_assembly`:

    ```julia
    function on_service_complete_srv_assembly(station, item, sim)
        pcts = station_state_pct(station) # (1)
        st = station_state(station)
        sc = shift_capacity_scale(:sched_factory)
        set_gauge!(:assembly_working_pct, pcts.working_pct) # (2)
        set_gauge!(:shift_scale, sc)
        if mod(increment_counter!(:asm_completed), 5) == 0
            log_event!("[BOTTLENECK] srv_assembly state=$(st) work=$(round(pcts.working_pct; digits=1))% fail=$(round(pcts.failed_pct; digits=1))%")
        end
        return nothing
    end
    ```

    1. Reads live 7-state percentages directly from `srv_assembly`.
    2. Publishes live gauges discoverable inside **Live Vars** and **Run Replications & CIs**.

    4. Click **`Validate`** (confirms zero AST Safe Mode issues), test **`Dry-Run`** from the Inspector Hooks tab, and press **`++ctrl+s++`** (`Apply`).

=== "4. Run, Inspect 7-State SimPlot & Verify with Replications"

    1. Drop a **Chart Station** (`chart_bottleneck_hud`) from Catalog and configure a `stacked_bar` subplot plotting `working_pct`, `setup_pct`, `blocked_pct`, `failed_pct`, `starved_pct`, `off_shift_pct`, and `bottleneck_score_pct` for `srv_cnc`, `srv_assembly`, and `srv_pack`.
    2. Switch to **`3D`**, click **▶ Run**, open **`Charts`**, and watch the `50 s` to `70 s` `Meal Break` turn all active stations to `Off-Shift` simultaneously before resuming smoothly at `t = 70 s`.
    3. Open **`Tools -> Run Replications & CIs`** (`Replications = 5`, `Warm-up = 20 s`, `Horizon = 240 s`) and click **Run Replications** to inspect the **Primary Bottleneck** banner and the 9-column 7-state station table.

![Tutorial 5 Live 7-State Bottleneck SimPlot](../assets/tutorials/t05_02_line_bottleneck_simplot.png)

*Real-time `SimPlot` 7-State Bottleneck Breakdown stacked bars showing `srv_assembly` leading active working occupancy alongside `srv_cnc` setup/failure slices.*

![Live 7-State Bottleneck Breakdown Animation](../assets/media/04_bottleneck_breakdown.gif)

*Animated 7-state bottleneck convergence during live simulation playback ([download MP4](../assets/media/04_bottleneck_breakdown.mp4)).*

![Tutorial 5 Multi-Replication Bottleneck Report](../assets/tutorials/t05_03_line_replications.png)

*`Run Replications & CIs` Primary Bottleneck summary and 9-column 7-state station table across 5 independent runs.*

---

## Checkpoint Verification Table

Compare your finished line (`t = 240 s`, `warmup = 20 s`, `5` replications) against the verified baseline below *(exact numbers verified automatically in CI)*:

| Checkpoint | Verified Baseline | Why It Happens Physically |
| :--- | :--- | :--- |
| **Primary Bottleneck Station** | **`srv_assembly` (`70.5%` working)** | Highest active-period dominance (`4.8 s` cycle + cycle-count tool tip changes)[^roser2002] |
| **`srv_cnc` Changeover (`Setup %`)** | **`17.0%`** (`13.2%` working) | 2-part batch size (`A, A, B, B, C, C`) triggers `2.0–3.0 s` setups on every family switch |
| **`srv_cnc` Spindle Wear (`Failed %`)** | **`13.6%`** | `operating_time` breakdown accrues strictly during active cutting and pauses on break/blocking |
| **Off-Shift Consistency (`Off-Shift %`)** | **`18.2%`** (`20 s / 120 s` window) | All 4 scheduled elements pause cleanly during `50..70 s` and `170..190 s` meal breaks |
| **`srv_assembly` Custom Telemetry** | `counter.asm_completed > 0`, `gauge.assembly_working_pct > 0` | Written by `on_service_complete_srv_assembly` and visible in `Select KPIs...` |

## Experiment & Explore Challenges

1. **Batch Size vs. WIP Trade-Off:** Change `skus` in `on_entry_q_staging` from pairs (`A, A, B, B, C, C`) to singletons (`A, B, C`) vs. lots of 6 (`A x 6, B x 6, C x 6`) and re-run **Run Replications & CIs**. How much `Setup %` drops at `srv_cnc`, and how does `srv_pack` throughput change while `srv_assembly` remains the constraint?
2. **Double-Spindle or Parallel Assembly:** Increase `srv_assembly` `Servers` from `1` to `2` in **Process**, re-run replications, and observe the **Primary Bottleneck** badge shift upstream!

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^roser2002]: Roser, Christoph and Nakano, Masaru and Tanaka, Minoru (2002). *Shifting Bottleneck Detection*. Proceedings of the 2002 Winter Simulation Conference (WSC 2002), pp. 1079–1086. [DOI: 10.1109/WSC.2002.1166360](https://doi.org/10.1109/WSC.2002.1166360)
[^hopp2011]: Hopp, Wallace J. and Spearman, Mark L. (2011). *Factory Physics*. Waveland Press.

<!-- END:BIB_FOOTNOTES -->
