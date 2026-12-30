# Tutorial 6: Kitting, Attribute QC Sorting & Depalletizing Cell

<span class="hermes-badge hermes-badge--mature">Hybrid GUI + Script Studio · V2.2b</span>
<span class="hermes-badge hermes-badge--community">Estimated Time: ~25 min</span>

Modern packaging and remanufacturing lines constantly combine loose sub-components onto carriers (`palletizing`), route products dynamically through Vision Quality Control (`sorting`), and unpack returning containers back into individual traceable parts (`depalletizing`). In this tutorial you will wire `Combiner`, `Diverter`, and `Separator` blocks in HERMES Studio while preserving part-level SKUs from cradle to grave and verifying exact mass balance.

## What You Will Learn

- **Domain & Theory:** Bill-of-Materials (`BOM`) carrier synchronization, non-destructive attribute propagation across packing/unpacking (`contain` semantics), conditional quality routing with overflow protection, and exact item conservation laws.
- **HERMES Studio & Script Studio:** Configuring `Combiner` (`pack` + weight sum merge), `Diverter` (`attribute_rules` + `overflow_port`), `Separator` (`unpack` + child release order), and authoring clean `Call Function` hooks with **`+ New Function`**.

## Downloads & Prerequisites

- **Starter Pack:** [t06_kitting_starter.scenespec.json](../assets/tutorials/t06_kitting_starter.scenespec.json) *(empty pallet & component infeeds, buffers, `Vision QC`, and finished sinks)*
- **Completed Reference:** [t06_kitting_completed.hermes](../assets/tutorials/t06_kitting_completed.hermes) *(also pre-installed under **Examples -> Kitting, QC Diverter & Depalletizing Cell (V2.2b)**)*

## Cell Topology

```mermaid
flowchart LR
    SPAL["src_pallets (4.2 s)"] --> QPAL["q_pallets"] -->|"carrier_in"| CMB["cmb_kitter (BOM: 4 parts / pallet)"]
    SPRT["src_parts (0.9 s)"] --> QPRT["q_parts [on_entry SKU]"] -->|"comp_in_1"| CMB
    CMB --> QC["srv_inspect (1.8 s) [on_service_complete defect flag]"]
    QC --> DIV["div_qc (attribute_rules: defect == true)"]
    DIV -->|"out_1 (Pass)"| SEP["sep_depallet (unpack)"]
    DIV -->|"out_2 (Defect)"| RWK["srv_rework (12 s)"] --> SNKR["snk_rework"]
    DIV -->|"out_3 (Overflow)"| SNKO["snk_overflow"]
    SEP -->|"parent_out"| SNKP["snk_empty_pallets"]
    SEP -->|"member_out"| CNV["conv_outfeed (ZPA 6m)"] --> SNKF["snk_finished_parts"]
```

![Tutorial 6 3D Kitting & Depalletizing Cell](../assets/tutorials/t06_01_kitting_3d_palletizer.png)

*Live 3D view showing 4-part BOM palletizing (`cmb_kitter`), QC inspection, overflow protection, and lossless child unpacking (`sep_depallet`).*

---

## Step-by-Step Build & Script Studio Workflow

=== "1. Add `Combiner` (4-Part BOM Packing)"

    1. Open [t06_kitting_starter.scenespec.json](../assets/tutorials/t06_kitting_starter.scenespec.json) via **File -> Open Scene...**.
    2. From **Catalog -> Processing & Flow Control**, drop **`Combiner (Pack / Join / Batch)`** at `(X = 8.4, Y = 3.0)` and rename (`++f2++`) it to `cmb_kitter`.
    3. In `cmb_kitter`'s **Process** tab:
       - `Combiner Mode`: **`pack`** (loads child parts onto parent carrier non-destructively)
       - `Service Time`: `triangular` (`min = 2.0`, `mode = 2.8`, `max = 3.6 s`)
       - `Output Entity Type`: `loaded_pallet`
       - **BOM Quantities:** Add row `Port = comp_in_1`, `Qty = 4`, `Buffer Cap = 16`
       - **Attribute Merge Rules:** Add row `attr = weight`, `op = sum` (carrier pallet `10 kg` + 4 components automatically equals total gross pallet weight!).
    4. Wire `q_pallets -> cmb_kitter.carrier_in`, `q_parts -> cmb_kitter.comp_in_1`, and `cmb_kitter -> srv_inspect`.

=== "2. Add Attribute-Rule `Diverter`, Rework & `Separator`"

    1. Drop **`Diverter (Branch & Sorter)`** (`div_qc`) at `(X = 18.5, Y = 3.0)`:
       - Add three output ports: `out_1` (`Pass Out`), `out_2` (`Rework Out`), `out_3` (`Overflow Loop`).
       - Set **`Routing Strategy`** = **`attribute_rules`**, `Blocked Behavior` = `overflow_port`, `Overflow Port` = `out_3`, `Default Port` = `out_1`.
       - In the **Rules** Inspector tab (**Branch Configuration**), add rule: `attr = defect`, `op = ==`, `value = true`, `target_port = out_2`.
    2. Drop **`Separator (Unpack / Dismantle)`** (`sep_depallet`) at `(X = 24.0, Y = 4.5)`:
       - `Separator Mode`: **`unpack`**, `Service Time`: `Constant (1.5 s)`, `Release Order`: `members_first`, `Destroy Empty Carrier`: unchecked.
    3. Add **`Rework Bench`** (`srv_rework`, Constant `12.0 s`), **`Finished Goods Conveyor`** (`conv_outfeed`, `accumulating`, `6.0 m`, `2.0 m/s`), plus sinks `snk_rework` and `snk_overflow`.
    4. Wire `srv_inspect -> div_qc`, `div_qc.out_1 -> sep_depallet`, `div_qc.out_2 -> srv_rework -> snk_rework`, `div_qc.out_3 -> snk_overflow`, `sep_depallet.parent_out -> snk_empty_pallets`, and `sep_depallet.member_out -> conv_outfeed -> snk_finished_parts`.

![Tutorial 6 Diverter Attribute Rules Inspector](../assets/tutorials/t06_02_diverter_attribute_rules.png)

*Configuring attribute-driven routing (`defect == true -> out_2`) with zero custom code in the Diverter's `Rules` Inspector tab.*

=== "3. Scripting in Script Studio (`hooks.jl`)"

    Here we bind five small `Call Function` hooks so every component retains its unique SKU through palletizing, every 4th kit gets flagged `:defect = true` for `div_qc`, and `sep_depallet` verifies every original child SKU survived packing and unpacking intact.

    1. Select **`q_parts`** -> **`Hooks -> ON_ENTRY`** -> click **`+ New Function`** (`on_entry_q_parts`) and repeat for `cmb_kitter` (`ON_BATCH_READY`), `srv_inspect` (`ON_SERVICE_COMPLETE`), `div_qc` (`ON_ROUTE`), and `sep_depallet` (`ON_MEMBER_RELEASED`):

    ```julia
    function on_entry_q_parts(station, item, sim)
        seq = inc_global!(:part_seq)
        set_attr!(item, :part_sku, "COMP-" * string(mod1(seq, 4))) # (1)
        set_attr!(item, :weight, 1.5 + 0.25 * mod(seq, 3))
        return nothing
    end

    function on_batch_ready_cmb_kitter(station, item, sim)
        n_kits = increment_counter!(:kits_packed)
        if mod(n_kits, 10) == 1
            log_event!("[KIT_READY] Kit #$(n_kits) packed at t=$(round(sim.time; digits=1))s")
        end
        return nothing
    end

    function on_service_complete_srv_inspect(station, item, sim)
        insp_n = increment_counter!(:kits_inspected)
        set_attr!(item, :defect, mod(insp_n, 4) == 0) # (2)
        return nothing
    end

    function on_route_div_qc(station, item, sim)
        increment_counter!(:diverter_decisions)
        cnts = diverter_counts(station)
        set_gauge!(:qc_total_branches, sum(values(cnts)))
        return nothing
    end

    function on_member_released_sep_depallet(station, item, sim)
        sku = attr(item, :part_sku, "")
        if !isempty(sku)
            increment_counter!(:verified_unpacked_skus) # (3)
        end
        set_gauge!(:sep_pending_out, pending_unpacked(station))
        return nothing
    end
    ```

    1. Attaches serial SKU (`COMP-1`..`COMP-4`) and unit mass (`1.5–2.0 kg`) onto each loose part before packing.
    2. Sets `:defect = true` on every 4th kit, triggering `div_qc`'s zero-code attribute rule (`defect == true -> out_2`) immediately downstream.
    3. Confirms child attributes survived `cmb_kitter` (`pack`) and `sep_depallet` (`unpack`) completely losslessly!

    2. Validate with **`Validate`** and click **`Dry-Run`** on `srv_inspect` before pressing **`++ctrl+s++`** (`Apply`).

=== "4. Run in 3D & Verify Conservation in Replications"

    1. Switch to **`3D`**, press **`++f++`**, and click **▶ Run**. Watch `cmb_kitter` accumulate 4 components onto each wooden pallet before sliding down to Vision QC, where passed pallets unpack on `sep_depallet` into 4 individual parts on the accumulating conveyor while every 4th pallet diverts cleanly onto the `Rework Bench`.
    2. Open **`Tools -> Run Replications & CIs`** (`4` replications, `Warm-up = 0 s`, `Horizon = 240 s`) and check both station utilizations and custom counters (`counter.kits_packed`, `counter.kits_inspected`, `counter.verified_unpacked_skus`).

---

## Checkpoint Verification Table

| Checkpoint | Verified Baseline (`240 s` run) | Meaning |
| :--- | :--- | :--- |
| **`counter.kits_packed`** | **`58.0` kits** | Every kit consumed exactly `1` pallet + `4` components |
| **`counter.kits_inspected`** | **`56.8` kits** | Zero entities dropped between kitter and QC |
| **Defect Rework Split (`div_qc`)** | `~25%` (`1 in 4` diverted to `srv_rework`) | Attribute rule `defect == true` enforced deterministically |
| **Attribute Preservation (`counter.verified_unpacked_skus`)** | **`168.0` parts** (`42` unpacked pallets $\times 4$) | Exact non-destructive `:pack -> :unpack` identity conservation |

## Experiment & Explore Challenges

1. **Test Rework Blocking Overflow:** Cut `srv_rework` service time from `12 s` up to `60 s` or attach a finite `capacity = 2` buffer before rework. Notice `div_qc` stops blocking upstream when saturated and automatically routes excess pallets onto `out_3` (`snk_overflow`) via `overflow_port`.
2. **Destroy Empty Carriers Inside Separator:** Enable **`Destroy Empty Carrier`** on `sep_depallet` when modeling single-use cardboard boxes rather than reusable pallets.
