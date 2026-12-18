# Charts, Live Telemetry & Data Tables

HERMES Studio combines a GPU-accelerated **SimPlot** window (powered by C++20 Dear ImGui, ImPlot, and ImPlot3D), a live KPI status bar, interactive signal FX, and editable FIDS / schedule tables.

## 1. Opening & Configuring SimPlot (`Charts`)

Click **`Charts`** in the top-right toolbar (or drop any Instrumentation component such as **`Chart Station`**, **`2D Oscilloscope Scope`**, **`Digital Gauge`**, **`Distribution Histogram`**, **`3D Phase Scope`**, or **`X-Y Scatter Scope`** from **Catalog**) to open the floating **SimPlot** studio window:

![Live SimPlot Charts & Telemetry](../assets/studio-guide/05_simplot_live_charts.png)

*Hardware-accelerated `SimPlot` charts streaming live queue/conveyor telemetry alongside the animated 3D viewport and bottom KPI bar.*

- Each `Chart Station` in your scene appears as an interactive tab (`📊 <Title>`).
- Pan and zoom any time series or phase plot with smooth 60+ fps hardware rendering — even while 50,000 entities or thousands of DES events advance per second.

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

!!! info "Community Edition Export Attribution"
    In Free Community Edition (`v0.1.0-beta`), exported PNG plots, CSV telemetry files, and Verification Dossier Markdown reports include a clean **Community Edition (Non-Commercial)** attribution notice. Commercial Indie and Pro licenses remove Community watermarks/footers automatically.

Next: customize behavior in Julia without rebuilding the engine in [Script Studio & Julia REPL](script-studio-and-repl.md).
