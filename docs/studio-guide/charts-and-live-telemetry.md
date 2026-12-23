# Charts, Live Telemetry & Data Tables

HERMES Studio combines a GPU-accelerated **SimPlot** window (powered by C++20 Dear ImGui, ImPlot, and ImPlot3D), a live KPI status bar, interactive signal FX, and editable FIDS / schedule tables.

## 1. Opening & Configuring SimPlot (`Charts`)

Click **`Charts`** in the top-right toolbar (or drop any Instrumentation component such as **`Chart Station`**, **`2D Oscilloscope Scope`**, **`Digital Gauge`**, **`Distribution Histogram`**, **`3D Phase Scope`**, or **`X-Y Scatter Scope`** from **Catalog**) to open the floating **SimPlot** studio window:

![Live SimPlot Charts & Telemetry](../assets/studio-guide/05_simplot_live_charts.png)

*Hardware-accelerated `SimPlot` charts streaming live queue/conveyor telemetry alongside the animated 3D viewport and bottom KPI bar.*

- Each `Chart Station` in your scene appears as an interactive tab (`📊 <Title>`).
- **7-State Bottleneck Breakdown & Fleet KPIs:** Configure `stacked_bar` subplots for station states (`working_pct`, `setup_pct`, `starved_pct`, `blocked_pct`, `waiting_resource_pct`, `failed_pct`, `off_shift_pct`) as well as `storage_rack` fill and `transporter` / `resource_pool` utilization charts.
- Pan and zoom any time series or phase plot with smooth 60+ fps hardware rendering, even while 50,000 entities or thousands of DES events advance per second.

![SimPlot 7-State Bottleneck Breakdown Stacked Bars](../assets/studio-guide/12_simplot_7state_bottleneck.png)

*Live `SimPlot` `Bottleneck Breakdown` preset comparing active vs. setup, blocked, failed, starved, and off-shift slices across machines.*

## 2. Analytical Reference Curve Overlays

Compare live simulation output directly against mathematical theory inside **SimPlot**:

- In a Chart Station's **Reference Curves** configuration, overlay analytical steady-state curves (for example, $M/M/1$ or $M/M/c$ waiting time $W_q$, Weidmann pedestrian fundamental diagram $v(\rho)$, or verification milestone bands) directly onto live streaming traces.
- This bridges visual inspection with the formal pass/fail rules inside the [Verification Dossier Builder](verification-dossier-builder.md).

## 3. Bottom KPI Status Bar & Live Variable Dock

While a run is active, the bottom status bar streams plant-wide health metrics in real time:

| Readout | Meaning |
| :--- | :--- |
| **`WIP`** | Total work-in-process entities currently inside active queues, conveyors, and servers |
| **`In` / `Out`** | Cumulative entities generated vs. completed at sinks |
| **`Rate`** | Instantaneous system throughput (`entities / s`) |
| **`Cycle`** | Mean observed sojourn / cycle time (`s`) |
| **`LL`** | Live **Little's Law** consistency indicator (`WARMING_UP` vs. converged steady-state check $L \approx \lambda W$) |
| **Diagnostics** | Live graph/port error & warning counter (click to jump directly to offending element) |
| **Speed** | Simulation pacing multiplier (`1.00x` real-time up to maximum unconstrained engine speed) |

- **Live Variable Dock & Signal Pulse FX:** Open **`Tools`** -> **Live Vars** to watch global counters and signals (`get_global`, `send_signal!`) update live, paired with visual pulse rings emitted along 2D/3D signal wires whenever `emit_port_event!` or controller trips fire.

## 4. Data Tables & Schedule Editor (`data_table`)

Use **`Data Table & Schedule (FIDS)`** elements to drive arrival tables, multi-SKU routing lookups, flight waves, or verification milestones:

- Add, rename, reorder, and edit columns inline.
- Import external CSV/JSON schedules cleanly or export table snapshots directly from the Table Editor panel.

## 5. Exporting Plots & CSV Telemetry

From the **SimPlot** toolbar:

- **`💾 Export CSV`:** Writes raw time-series telemetry cleanly to a timestamped CSV (`simplot_export_<timestamp>.csv` in the Studio user data folder).
- **`📷 300 DPI Export`:** Saves a publication-resolution PNG snapshot of the active chart.

## 6. Batch Experiments: `Run Replications & CIs`

Single runs can mislead whenever random arrivals, cycle times, or breakdowns exist. Click **`Tools -> Run Replications & CIs`** to execute multi-seed experiments in parallel with zero rendering overhead:

1. Configure **Replications** ($n$), **Warm-up (s)** (post-warmup stats reset), **Horizon (s)**, **Base Seed**, and **Confidence** (`90%`, `95%`, `99%`).
2. Click **Run Replications**. HERMES computes exact sample means, Student-$t$ confidence intervals ($\bar{X} \pm \text{CI}$), min/max ranges, a **Primary Bottleneck** summary banner, a **9-column 7-State Station Breakdown** table, a **Shared Resources & Transporter Fleets** table (auto-displayed when active), and auto-discovered **Custom Script KPIs** (`counter.*`, `tally.*`, `gauge.*`, `global.*`).
3. Click **`Select KPIs...`** to filter displayed metrics by category (saved inside `scene.replication_kpis`), and click **`Export CSV`** to save both summary CI tables and raw per-seed replications.

![Batch Replications, Custom KPIs & Select KPIs Picker](../assets/studio-guide/11_replications_and_select_kpis.png)

*Completed multi-seed replication report displaying the **Primary Bottleneck** banner, Student-$t$ 95% confidence bounds, auto-discovered custom KPIs, and **`Select KPIs...`** controls.*

!!! info "Community Edition Export Attribution"
    In Free Community Edition (`v0.2.0-beta`), exported PNG plots, CSV telemetry files, and Verification Dossier Markdown reports include a clean **Community Edition (Non-Commercial)** attribution notice. Commercial Indie and Pro licenses remove Community watermarks and footers automatically.

Next: customize behavior in Julia without rebuilding the engine in [Script Studio & Julia REPL](script-studio-and-repl.md).
