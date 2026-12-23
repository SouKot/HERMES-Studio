# Tutorial 4: Open 3-Node Jackson Network (Zero-Code V&V)

<span class="hermes-badge hermes-badge--mature">Zero Code · GUI + Analytical V&amp;V</span>
<span class="hermes-badge hermes-badge--community">Estimated Time: ~20 min</span>

Can a multi-station factory or quality inspection loop with probabilistic rework really match textbook queueing theory on the first run? In this tutorial you will build an open 3-node **Jackson queueing network** completely inside HERMES Studio's GUI (using zero code), solve its branching and feedback flow balance equations by hand in two minutes, and confirm your simulated 95% confidence intervals against exact closed-form theory.

## What You Will Learn

- **Domain & Theory:** Open Jackson networks[^jackson1957], Markovian flow balance equations ($\lambda_i = \gamma_i + \sum_j \lambda_j p_{ji}$), why a 20% rework loop multiplies upstream utilization, and why warm-up exclusion + 20 replications matter.
- **HERMES Studio:** Wiring probabilistic **`Diverter`** branches, drawing feedback loops cleanly in **2D**, checking **Diagnostics**, and running **`Tools -> Run Replications & CIs`**.

## Downloads & Prerequisites

- **Starter Pack:** [t04_jackson_starter.scenespec.json](../assets/tutorials/t04_jackson_starter.scenespec.json) *(contains Intake Node 1, Upper Branch Node 2, and Exit Sink)*
- **Completed Reference:** [t04_jackson_completed.scenespec.json](../assets/tutorials/t04_jackson_completed.scenespec.json) *(also pre-installed under **Examples -> V&V Benchmarks -> 5. Open 3-Node Jackson Network**)*
- **Helpful Reading:** [Simulation in 15 Minutes](../concepts/simulation-in-15-minutes.md) and [Statistical Rigor & Replications](../concepts/statistical-rigor-and-replications.md)

## Network Topology

```mermaid
flowchart LR
    SRC["src_arrivals (Exp 4.0 s, γ1 = 0.25/s)"] --> Q1["q_node1"] --> S1["srv_node1 (Exp 1.8 s)"]
    S1 --> D1["div_split (60% / 40%)"]
    D1 -->|"out_1 (60%)"| Q2["q_node2"] --> S2["srv_node2 (Exp 3.0 s)"] --> SNK["snk_exit"]
    D1 -->|"out_2 (40%)"| Q3["q_node3"] --> S3["srv_node3 (Exp 3.5 s)"] --> D2["div_rework (80% / 20%)"]
    D2 -->|"out_1 (80%)"| SNK
    D2 -->|"out_2 (20% Rework)"| Q1
```

![Tutorial 4 Jackson Network 2D Topology](../assets/tutorials/t04_01_jackson_topology.png)

*2D layout of the 3-node open Jackson network with probabilistic `div_split` (`60%`/`40%`) and `div_rework` (`20%` feedback loop into `q_node1`).*

---

## Exact Jackson Equations Before You Run

External jobs enter Node 1 at rate $\gamma_1 = 1 / 4.0 = 0.25\,\mathrm{job/s}$. Notice that `40%` of Node 1's outflow visits Node 3, and `20%` of Node 3's outflow loops right back into Node 1! Solving the **Jackson traffic balance equations**[^jackson1957] gives total arrival rate $\lambda_i$ at each station:

\begin{equation}
\lambda_1 = \gamma_1 + 0.2 \lambda_3 = \gamma_1 + (0.2)(0.4 \lambda_1) = \frac{0.25}{1 - 0.08} \approx 0.27174\,\mathrm{job/s} \label{eq:t04-lambda1}
\end{equation}

From $\eqref{eq:t04-lambda1}$, downstream effective arrival rates and utilizations $\rho_i = \lambda_i / \mu_i$ follow directly:

- **Node 1 (`1.8 s` mean):** $\rho_1 = 0.27174 \times 1.8 = 0.4891$ (`48.91%`).
- **Node 2 (`60%` branch, `3.0 s` mean):** $\lambda_2 = 0.6 \lambda_1 = 0.16304\,\mathrm{job/s}$, so $\rho_2 = 0.16304 \times 3.0 = 0.4891$ (`48.91%`).
- **Node 3 (`40%` branch, `3.5 s` mean):** $\lambda_3 = 0.4 \lambda_1 = 0.10870\,\mathrm{job/s}$, so $\rho_3 = 0.10870 \times 3.5 = 0.3804$ (`38.04%`).

By Jackson's product-form theorem[^jackson1957], each node behaves in steady state like an independent $M/M/1$ queue, giving total average system WIP $L$ and Little's Law sojourn time $W$ in $\eqref{eq:t04-wip}$:

\begin{equation}
L = \sum_{i=1}^{3} \frac{\rho_i}{1 - \rho_i} \approx 0.957 + 0.957 + 0.614 = 2.529\,\mathrm{jobs}, \qquad W = \frac{L}{\gamma_1} \approx 10.12\,\mathrm{s} \label{eq:t04-wip}
\end{equation}

---

## Step-by-Step Build Workflow (Zero Code)

=== "1. Open Starter & Add Probabilistic Branch Diverter"

    1. Open [t04_jackson_starter.scenespec.json](../assets/tutorials/t04_jackson_starter.scenespec.json) via **File -> Open Scene...** (`++ctrl+o++`).
    2. From **Catalog -> Processing & Flow Control**, drop **`Diverter (Branch & Sorter)`** at `(X = 2.0, Y = 0.0)` and rename (`++f2++`) it to `div_split`.
    3. In `div_split`'s **Process** / **Ports** / **Rules** Inspector tabs:
       - Ensure output ports `out_1` and `out_2` exist.
       - Set **`Routing Strategy`** = **`probabilistic`**, `Switch Time` = `0.0 s`, `Blocked Behavior` = `block_upstream`.
       - Set `Weight (out_1) = 0.6` and `Weight (out_2) = 0.4`.
    4. Wire `srv_node1 -> div_split` and `div_split.out_1 -> q_node2`.

=== "2. Add Node 3 Branch & 20% Rework Feedback Loop"

    1. Drop **`Queue / Staging Buffer`** (`q_node3`, `(X = 8.0, Y = -3.5)`, `Capacity = 200`, `FIFO`).
    2. Drop **`Server / Assembly Station`** (`srv_node3`, `(X = 14.0, Y = -3.5)`, `Servers = 1`, `Service Time = Exponential (mean = 3.5 s)`).
    3. Drop a second **`Diverter (Branch & Sorter)`** (`div_rework`, `(X = 20.0, Y = -3.5)`), `Routing Strategy = probabilistic`, `Weight (out_1) = 0.8` (Pass Out), `Weight (out_2) = 0.2` (Rework Loop).
    4. Wire the inspection path and loopback edge cleanly in **2D**:
       - `div_split.out_2 -> q_node3`
       - `q_node3 -> srv_node3`
       - `srv_node3 -> div_rework`
       - `div_rework.out_1 -> snk_exit`
       - **`div_rework.out_2 -> q_node1`** *(20% feedback loop)*
    5. Confirm the bottom-right **Diagnostics** pill reads **`VALID` (`0 errors`)**.

=== "3. Run Replications & Compare 95% CIs to Analytical Theory"

    1. Click **`Tools -> Run Replications & CIs`**.
    2. Set `Replications = 20`, `Warm-up (s) = 600`, `Horizon (s) = 7200`, `Base Seed = 42`, and `Confidence = 95%`.
    3. Click **Run Replications**. HERMES executes all 20 independent seeds (discarding the first `600 s` transient on every seed) and displays empirical means with exact Student-$t$ confidence intervals.

![Tutorial 4 Jackson Network Replication Results & CIs](../assets/tutorials/t04_02_jackson_replications_ci.png)

*Multi-replication Student-$t$ confidence intervals confirming simulated throughput, WIP, and node utilizations against exact Jackson network theory.*

---

## Checkpoint Verification Table

Compare your `20`-replication summary against $\eqref{eq:t04-lambda1}$ and $\eqref{eq:t04-wip}$:

| Metric | Analytical Target | Verified 20-Seed Simulation (`95%` CI) |
| :--- | :---: | :--- |
| **System Throughput** | `900.0 jobs/hr` ($\gamma_1 = 0.25\,\mathrm{s}^{-1}$) | **`900.1 ± 7.6 jobs/hr`** (`0.01%` diff) |
| **Node 1 Utilization (`srv_node1`)** | `48.91%` | **`49.12%`** (`0.21` pp diff) |
| **Node 2 Utilization (`srv_node2`)** | `48.91%` | **`49.08%`** (`0.17` pp diff) |
| **Node 3 Utilization (`srv_node3`)** | `38.04%` | **`38.12%`** (`0.08` pp diff) |
| **Mean Total WIP ($L$) & Sojourn ($W$)** | `2.529 jobs` / `10.12 s` | **`2.552 ± 0.082 jobs`** / **`10.203 s`** |

## Experiment & Explore Challenges

1. **Test Feedback Amplification:** Double rework probability on `div_rework` (`out_1 = 0.6, out_2 = 0.4`). Recalculate $\lambda_1 = 0.25 / (1 - 0.16) = 0.2976/s$ and check how quickly Node 1 and Node 2 utilizations jump past `53.6%` (`W` climbs nonlinearly per Kingman's law!).
2. **Add Warm-Up `Chart Station`:** Drop a **Chart Station** (`chart_jackson`) plotting `q_node1`, `q_node2`, and `q_node3` lengths over `t = 0..7200 s` to visualize transient ramp-up during `0..600 s`.

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^jackson1957]: Jackson, James R. (1957). *Networks of Waiting Lines*. Operations Research, Vol. 5(4), pp. 518–521. [DOI: 10.1287/opre.5.4.518](https://doi.org/10.1287/opre.5.4.518)

<!-- END:BIB_FOOTNOTES -->
