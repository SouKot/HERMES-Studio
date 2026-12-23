# Tutorial 1: 3-Stage Manufacturing Cell & Bottleneck Study

<span class="hermes-badge hermes-badge--mature">Zero Code · GUI Only</span>
<span class="hermes-badge hermes-badge--community">Estimated Time: ~15 min</span>

Build a physical discrete-event manufacturing cell inside HERMES Studio without writing a single line of code, inspect live queue buildup across a **zero-pressure accumulating (ZPA) conveyor**, verify **Little's Law** in real time, and quantify how stochastic **MTBF/MTTR** breakdowns shift the plant bottleneck.

## Downloads & Prerequisites

- **Starter Pack:** [t01_cell_starter.scenespec.json](../assets/tutorials/t01_cell_starter.scenespec.json) *(contains `Source_Raw`, `Queue_CNC`, and dual-spindle `Server_CNC`)*
- **Completed Reference:** [t01_cell_completed.scenespec.json](../assets/tutorials/t01_cell_completed.scenespec.json)
- **Prerequisite:** HERMES Studio installed and running ([Installation](../getting-started/installation.md)).

## Cell Topology

```mermaid
flowchart LR
    SRC["Source_Raw (Exp mean 3.0 s)"] --> QCNC["Queue_CNC (FIFO, cap 40)"]
    QCNC --> SCNC["Server_CNC (c=2, Tri 3.0/4.5/6.5 s)"]
    SCNC --> CONV["Conveyor_Transfer (ZPA, 6.0 m, 1.5 m/s, cap 8)"]
    CONV --> QASM["Queue_Assembly (FIFO, cap 40)"]
    QASM --> SASM["Server_Assembly (c=1, Exp mean 2.2 s, MTBF/MTTR)"]
    SASM --> SNK["Sink_Finished"]
```

## Analytical Baseline Before You Run

For a downstream single-server station subject to independent stochastic breakdowns (`MTBF`) and repairs (`MTTR`), steady-state Markov availability $A$ is given by $\eqref{eq:t01-avail}$:

\begin{equation}
A = \frac{\mathrm{MTBF}}{\mathrm{MTBF} + \mathrm{MTTR}} \label{eq:t01-avail}
\end{equation}

Dividing raw arrival rate $\lambda$ by effective capacity $\mu A$ gives the station's effective utilization $\rho_{\mathrm{eff}}$ in $\eqref{eq:t01-rho}$:

\begin{equation}
\rho_{\mathrm{eff}} = \frac{\lambda}{\mu \cdot A} \label{eq:t01-rho}
\end{equation}

And across the entire cell in steady state, Little's Law[^kleinrock1975] relates average total work-in-process $L$, arrival rate $\lambda$, and mean sojourn time $W$:

\begin{equation}
L = \lambda W \label{eq:t01-little}
\end{equation}

With $\lambda = 1 / 3.0 \approx 0.3333\,\mathrm{part/s}$, Assembly mean service $1/\mu = 2.2\,\mathrm{s}$ ($\mu \approx 0.4545\,\mathrm{part/s}$), $\mathrm{MTBF} = 120\,\mathrm{s}$, and $\mathrm{MTTR} = 15\,\mathrm{s}$:

- From $\eqref{eq:t01-avail}$, $A = 120 / (120 + 15) = 0.8889$ (`88.9%` uptime).
- From $\eqref{eq:t01-rho}$, $\rho_{\mathrm{eff}} = 0.3333 / (0.4545 \times 0.8889) \approx 0.825$ (`82.5%` effective busy + failure pressure), making **Assembly** tighter than **CNC** ($\rho_{\mathrm{CNC}} = (0.3333 \times 4.667) / 2 \approx 77.8\%$).

---

## Step-by-Step Instructions

=== "1. Open Starter & Inspect Stage 1"

    1. Launch HERMES Studio and open [t01_cell_starter.scenespec.json](../assets/tutorials/t01_cell_starter.scenespec.json) via **File -> Open Scene...** (`++ctrl+o++`).
    2. Click empty canvas and check **Scene Properties** in the right dock:
       - `Duration`: `7200.0 s` (2 simulated hours)
       - `Warmup`: `600.0 s`
       - `Random Seed`: `42`
       - `Mode`: `des_only`
    3. Click `Source_Raw` (`mean = 3.0 s`), `Queue_CNC` (`FIFO`, `cap = 40`), and `Server_CNC` (`c = 2`, Triangular `[3.0, 4.5, 6.5]`) to verify their **Process** tab settings.

=== "2. Add ZPA Conveyor & Downstream Assembly"

    From the left **Catalog** dock, place and position these five elements to the right of `Server_CNC`:

    1. **Material Handling -> `Belt / Roller Conveyor`**: rename (`++f2++`) to `Conveyor_Transfer` (`X = -0.5, Y = 0.0`). In **Process**:
       - `Conveyor Mode`: **`Zero-Pressure Accumulating`** (`accumulating`)
       - `Speed`: `1.5 m/s`, `Length`: `6.0 m`, `Capacity`: `8`
    2. **Storage & Queues -> `Queue / Staging Buffer`**: rename to `Queue_Assembly` (`X = 6.0, Y = 0.0`, `Capacity = 40`, `FIFO`).
    3. **Processing -> `Server / Assembly Station`**: rename to `Server_Assembly` (`X = 11.5, Y = 0.0`). In **Process**:
       - `Servers`: `1`
       - `Service Time`: `exponential`, `mean = 2.2 s`
       - `Failures`: **`MTBF / MTTR Stochastic Breakdowns`** (`MTBF = 120.0 s`, `MTTR = 15.0 s`)
    4. **I/O Boundary -> `Sink / Discharge`**: rename to `Sink_Finished` (`X = 17.0, Y = 0.0`).
    5. **Instrumentation & Scopes -> `Chart Station`**: rename to `Chart_CellKPIs` (`X = 0.0, Y = 8.0`).

=== "3. Wire Flow Connections & Verify Diagnostics"

    Connect output ports (`flow_out`) to downstream input ports (`flow_in`) cleanly on the **2D** canvas:

    - `Server_CNC` → `Conveyor_Transfer`
    - `Conveyor_Transfer` → `Queue_Assembly`
    - `Queue_Assembly` → `Server_Assembly`
    - `Server_Assembly` → `Sink_Finished`

    Check the bottom-right **Diagnostics** pill — it should display **`VALID` (`0 errors`)**.

=== "4. Run in 3D & Inspect SimPlot + Little's Law"

    1. Switch to **`3D`** in the top view switcher and click **Frame All** (or **`++f++`**).
    2. Click **▶ Run** and open **`Charts`** in the top-right bar to view **SimPlot** live charts.
    3. Drag the bottom-right **Speed** slider higher to simulate past the `600 s` warmup toward `7200 s`.
    4. Click `Server_Assembly` and watch its **`● Live`** Inspector tab alternate cleanly between busy and repair cycles while `Queue_Assembly` buffers parts upstream (and triggers ZPA accumulation on `Conveyor_Transfer` if `Queue_Assembly` fills).

=== "5. Verify Across 20 Replications (`Run Replications & CIs`)"

    Single random runs fluctuate around the true mean. Measure statistical confidence across seeds:

    1. Open **`Tools -> Run Replications & CIs`**.
    2. Set **Replications** to `20`, **Warm-up (s)** to `600`, **Horizon (s)** to `7200`, **Base Seed** to `42`, and **Confidence** to `95%`.
    3. Click **Run Replications**. Check the System KPIs table, 7-state Per-Station table (`Server_Assembly` vs. `Server_CNC`), and **Primary Bottleneck** summary banner.

---

## Checkpoint Verification Table

After running to $t = 7200\,\mathrm{s}$ (with `600 s` warmup and `Random Seed = 42`), check your numbers against these expected steady-state bounds:

| Metric | Analytical / Expected Target | How to Verify in Studio |
| :--- | :--- | :--- |
| **Total Throughput (`Rate`)** | `~0.333 parts/s` ($\approx 2,200$ post-warmup parts) | Bottom status bar `Rate` & `Out` counters |
| **`Server_CNC` Utilization** | `~77.8%` | Select `Server_CNC` -> **`● Live`** tab |
| **`Server_Assembly` Availability** | `88.9%` from $\eqref{eq:t01-avail}$ | Availability over 2h run (`120 / 135`) |
| **Little's Law Consistency (`LL`)** | Converged (`L ≈ λW` within `<= 2%`) | Bottom status bar `LL` indicator & WIP vs. Rate × Cycle |

*(Compare directly with [t01_cell_completed.scenespec.json](../assets/tutorials/t01_cell_completed.scenespec.json) if any KPI diverges.)*

## Challenges to Try Next

1. **Bottleneck Shift Sensitivity:** Edit `Server_Assembly` **Process -> MTBF** from `120.0 s` down to `45.0 s`. Recalculate $\eqref{eq:t01-avail}$ and $\eqref{eq:t01-rho}$ ($\rho_{\mathrm{eff}} > 1$!), re-run, and watch `Queue_Assembly` grow unbounded and backpressure onto the ZPA conveyor.
2. **Parallel Assembly Mitigations:** With `MTBF = 45.0 s`, increase `Server_Assembly` capacity to `2` servers (or reduce mean service time from `2.2 s` to `1.5 s`) and export a **`📷 300 DPI Export`** comparison plot from SimPlot.

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^kleinrock1975]: Kleinrock, Leonard (1975). *Queueing Systems, Volume I: Theory*. Wiley-Interscience. [https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101](https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101)

<!-- END:BIB_FOOTNOTES -->
