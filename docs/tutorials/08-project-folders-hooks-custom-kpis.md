# Tutorial 8: Project Folders, Modular Julia Hooks & Custom SLA KPIs

<span class="hermes-badge hermes-badge--mature">Project Folder · Script Studio · Custom KPIs</span>
<span class="hermes-badge hermes-badge--community">Estimated Time: ~25 min</span>

When a simulation model grows beyond one or two small functions, storing inline scripts inside a large JSON file becomes awkward for editing and impossible to diff cleanly in Git. In this tutorial you will work with HERMES Studio's **Project Folder** architecture (`hermes.project.json`, `model.scenespec.json`, and modular `scripts/*.jl`), track custom business SLA KPIs (`counter.*`, `tally.*`, `gauge.*`), monitor them across **Run Replications & CIs**, and export a portable `.hermes` bundle.

## What You Will Learn

- **Domain & Rigor:** Separating reusable domain logic (`scripts/kpis.jl`) from element event hooks (`scripts/hooks.jl`), tracking Service-Level Agreement (SLA) pass/fail ratios alongside VIP cohort tail performance, and avoiding single-seed bias.
- **HERMES Studio & Script Studio:** Importing `.hermes` bundles as live Project Folders, creating multi-file Julia functions, using **`Dry-Run`** and `log_event!`, selecting custom KPIs in **`Select KPIs...`**, and exporting filtered multi-seed CSVs.

## Downloads & Prerequisites

- **Starter Pack:** [t08_project_starter.hermes](../assets/tutorials/t08_project_starter.hermes) *(unpacks physical Priority Order bench + empty `scripts/kpis.jl` and `scripts/hooks.jl` stubs)*
- **Completed Reference:** [t08_project_completed.hermes](../assets/tutorials/t08_project_completed.hermes) *(also pre-installed under **Examples -> Project Folder & Custom SLA KPIs (T08)**)*
- **Recommended Reading:** [Project Folders & Portable Bundles](../studio-guide/project-folders-and-bundles.md) and [Lifecycle Hooks Guide](../scripting/hooks-guide.md)

## Workflow & Module Separation

```mermaid
flowchart LR
    SRC["src_orders (Exp 2.5 s)"] --> QO["q_orders (Priority) [on_entry_q_orders]"]
    QO --> SRV["srv_fulfill (Tri 1.4/2.0/2.8 s) [on_complete_srv_fulfill]"]
    SRV --> SNK["snk_shipped"]
    HOOKS["scripts/hooks.jl"] -->|"calls evaluate_order_sla!"| KPIS["scripts/kpis.jl"]
    KPIS -->|"counter.sla_met / tally.order_cycle_time / gauge.live_wip"| REP["Run Replications & Select KPIs..."]
```

![Tutorial 8 Project Folder & Script Studio Hook Editing](../assets/tutorials/t08_01_project_folder_hooks.png)

*Editing modular `scripts/hooks.jl` inside Script Studio with `Used by:` element bindings, `(station, item, sim)` documentation, and the `Essentials (~45)` helper drawer.*

---

## Step-by-Step Authoring & Experiment Workflow

=== "1. Import the Starter `.hermes` Bundle as a Project Folder"

    1. Download [t08_project_starter.hermes](../assets/tutorials/t08_project_starter.hermes).
    2. In HERMES Studio, click **File -> Import Portable Bundle (`.hermes`)...**, pick `t08_project_starter.hermes`, and choose a clean folder (for example, `my_sla_project`).
    3. Studio unpacks the exact Project Folder on disk and opens it automatically:
       - `hermes.project.json` (tracks only declared project files, ignoring scratch files)
       - `model.scenespec.json` (`src_orders -> q_orders (Priority) -> srv_fulfill -> snk_shipped`)
       - `scripts/kpis.jl` and `scripts/hooks.jl` (`order = 1` and `order = 2`, loaded deterministically into `UserModelModule`).

=== "2. Scripting in Script Studio (`kpis.jl` + `hooks.jl`)"

    Instead of mixing KPI math directly inside hook stubs, place reusable SLA evaluation in `scripts/kpis.jl` and keep lifecycle wiring crisp inside `scripts/hooks.jl`.

    1. Open **Script Studio** (`Scripts`) and select **`scripts/kpis.jl`** in the left Explorer tree. Author `evaluate_order_sla!`:

    ```julia
    # Shared SLA Telemetry Helpers (scripts/kpis.jl)
    function evaluate_order_sla!(station, item, sim; sla_limit::Float64=8.0)
        t_in = attr(item, :order_start_t, sim.time) # (1)
        cycle_t = max(0.0, sim.time - t_in)
        record_tally!(:order_cycle_time, cycle_t) # (2)
        if cycle_t <= sla_limit
            increment_counter!(:sla_met)
        else
            increment_counter!(:sla_missed)
        end
        if attr(item, :vip, false)
            record_tally!(:vip_cycle_time, cycle_t) # (3)
        end
        set_gauge!(:live_wip, Float64(queue_length(:q_orders) + in_service(station))) # (4)
        return cycle_t
    end
    ```

    1. Reads the entry timestamp attached to each order on arrival.
    2. Records every finished order's total sojourn time under `tally.order_cycle_time` (mean $\pm$ CI reported automatically across replications).
    3. Tracks Priority VIP cohort performance separately under `tally.vip_cycle_time` so you can verify VIP service vs. overall cycle time.
    4. Updates a live WIP gauge reported as `gauge.live_wip`.

    2. Now bind the two hooks via the GUI: select **`q_orders`** -> **`Hooks -> ON_ENTRY -> + New Function`** (`on_entry_q_orders`), then select **`srv_fulfill`** -> **`Hooks -> ON_SERVICE_COMPLETE -> + New Function`** (`on_complete_srv_fulfill`):

    ```julia
    function on_entry_q_orders(station, item, sim)
        set_attr!(item, :order_start_t, sim.time)
        if rand_uniform() < 0.25 # (1)
            set_attr!(item, :vip, true)
            set_priority!(item, 2)
        else
            set_attr!(item, :vip, false)
            set_priority!(item, 1)
        end
        return nothing
    end

    function on_complete_srv_fulfill(station, item, sim)
        cycle_t = evaluate_order_sla!(station, item, sim; sla_limit=8.0) # (2)
        done = increment_counter!(:orders_audited)
        if mod(done, 100) == 0
            log_event!("[SLA_AUDIT] #$(done) cycle=$(round(cycle_t; digits=2))s vip=$(attr(item, :vip, false)) at t=$(round(sim.time; digits=1))s") # (3)
        end
        return nothing
    end
    ```

    1. Assigns `25%` VIP status reproducibly using HERMES's deterministic PRNG stream (`rand_uniform()`).
    2. Calls your shared helper function loaded from `scripts/kpis.jl`.
    3. Logs every 100th completion to **Live Vars & Logs** so you can monitor audits live without flooding the console.

    3. Click **`Validate`** in Script Studio (`0` AST Safe Mode errors), click **`Dry-Run`** on `srv_fulfill`'s Inspector tab, and press **`++ctrl+s++`**. *(You can also edit `scripts/kpis.jl` externally in VS Code or Zed and HERMES reloads disk changes automatically!)*

=== "3. Monitor Custom KPIs in `Run Replications & CIs` & Export CSV"

    1. Open **`Tools -> Run Replications & CIs`**.
    2. Set `Replications = 10`, `Warm-up = 120 s`, `Horizon = 1800 s`, `Base Seed = 42`, and `Confidence = 95%`, then click **Run Replications**.
    3. Once complete, click **`Select KPIs...`**:
       - Search `"sla"` or `"cycle"` in the picker. Notice `counter.sla_met`, `counter.sla_missed`, `tally.order_cycle_time`, `tally.vip_cycle_time`, and `gauge.live_wip` were **discovered automatically** alongside built-in System and 7-state Station KPIs!
       - Check only the KPIs you want management to see, close the picker (saved inside `model.scenespec.json -> replication_kpis`), and click **Export CSV**.
    4. Click **File -> Export Portable Bundle (`.hermes`)...** to share your completed Project Folder as a single archive.

![Tutorial 8 Custom SLA KPIs in Replications & Select KPIs](../assets/tutorials/t08_02_custom_kpis_replication.png)

*Auto-discovered custom KPIs (`counter.sla_met`, `counter.sla_missed`, `tally.order_cycle_time`, `tally.vip_cycle_time`, `gauge.live_wip`) aggregated with Student-$t$ 95% confidence bounds.*

---

## Checkpoint Verification Table

| KPI Metric | Verified 10-Seed Result (`warmup=120 s`, `horizon=1800 s`) | Verification Note |
| :--- | :--- | :--- |
| **`counter.sla_met` / `counter.sla_missed`** | **`555.3 ± 17.8` met** / **`150.3` missed** | Mean & 95% CI exclude `120 s` warm-up period |
| **`tally.vip_cycle_time` vs. `tally.order_cycle_time`** | **`4.19 s` VIP** vs. **`6.01 s` overall** | Priority `2` orders jump ahead of Priority `1` orders in `q_orders` |
| **`Select KPIs...` Persistence** | Saved in `model.scenespec.json` | Reopening the Project Folder restores your checked KPI filter |
| **AST Safe Mode Validation** | `0` violations | Verified automatically across both `kpis.jl` and `hooks.jl` |

## Experiment & Explore Challenges

1. **Tighten the SLA Target (`8.0 s -> 5.0 s`):** Edit `sla_limit=5.0` inside `scripts/hooks.jl`, press **`++ctrl+s++`**, and re-run 10 replications to quantify exactly how many orders shift from `counter.sla_met` to `counter.sla_missed`.
2. **Switch `q_orders` Back to `FIFO`:** Change `Priority` to `FIFO` in `q_orders`'s **Process** tab, re-run 10 replications, and verify that `tally.vip_cycle_time` climbs right back up to match `tally.order_cycle_time`!
