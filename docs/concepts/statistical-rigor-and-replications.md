# Statistical Rigor & Replications

Running a stochastic simulation once with `seed = 42` is like flipping a coin ten times and claiming the coin always lands heads 70% of the time. Randomness in arrival intervals, repair times, and routing creates variance from run to run. Production and engineering reviews require multi-seed averages paired with confidence intervals[^law2015].

---

## 1. The Empty-and-Idle Startup Bias (Warm-Up Period)

Almost every discrete-event model starts at $t = 0\,\mathrm{s}$ completely empty: empty buffers, idle machines, zero backlog. During the first few minutes or hours, items sail straight through with unrealistically short cycle times. Including those startup minutes in a steady-state average biases your reported WIP and wait time downward.

HERMES solves this cleanly via **`Warmup (s)`**:

- The engine still simulates $t \in [0, T_{\text{warm}}]$ normally so queues, machines, racks, and shifts reach realistic operating levels.
- At $t = T_{\text{warm}}$, statistical accumulators reset while physical items remain right where they are.
- Only data collected during $[T_{\text{warm}}, T_{\text{end}}]$ enters throughput, utilization, wait-time, resource, and custom script KPIs.

!!! tip "Quick Rule of Thumb for Steady-State Studies"
    Plot queue WIP in SimPlot during a single long run. Identify the time when WIP stops climbing monotonically and begins fluctuating around a steady band, then set `Warmup (s)` comfortably past that point (and run `Horizon (s)` at least $5\times$ to $10\times$ longer than warm-up)[^law2015].

---

## 2. Independent Seeds & Student-$t$ Confidence Intervals

Suppose you execute $n$ independent replications with distinct random seeds (`seed`, `seed + 1`, ..., `seed + n - 1`) and measure a KPI $X_1, X_2, \dots, X_n$ (for example, throughput in `parts/hr` or custom SLA misses):

\begin{equation}
\bar{X} = \frac{1}{n} \sum_{i=1}^{n} X_i, \qquad s^2 = \frac{1}{n - 1} \sum_{i=1}^{n} (X_i - \bar{X})^2 \label{eq:c04-mean-var}
\end{equation}

Because true population variance $\sigma^2$ is unknown from a finite sample of $n$ runs, the exact $(1 - \alpha)$ two-sided confidence interval uses the **Student-$t$ distribution** with $n - 1$ degrees of freedom[^law2015] in $\eqref{eq:c04-ci}$:

\begin{equation}
\bar{X} \;\pm\; t_{n-1,\, 1 - \alpha/2} \frac{s}{\sqrt{n}} \label{eq:c04-ci}
\end{equation}

For a 95% confidence interval ($\alpha = 0.05$) and $n = 20$ replications ($t_{19, 0.975} \approx 2.093$), halving the error bar width requires running roughly $4\times$ more replications because uncertainty shrinks with $1 / \sqrt{n}$.

---

## 3. Running Replications in HERMES Studio

1. Click **`Tools -> Run Replications & CIs`** in the top bar.
2. Set **Replications** (e.g. `20`), **Warm-up (s)**, **Horizon (s)**, **Base Seed**, and **Confidence** (`90%`, `95%`, or `99%`).
3. Click **Run Replications**. HERMES executes each seed in an isolated simulation instance with zero GUI rendering overhead and streams live progress.
4. Click **`Select KPIs...`** to focus on specific **System**, **Per-Station (7-state)**, **Resources & Transporters**, **Crowd**, or auto-discovered **Custom Script** KPIs (`counter`, `gauge`, `tally`, `global`), then click **Export CSV** for stakeholder reports containing both summary CIs and raw per-seed tables.

*(Your selected KPI filter saves directly inside the scene's `replication_kpis` metadata so reopening the model preserves your report layout.)*

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^law2015]: Law, Averill M. (2015). *Simulation Modeling and Analysis*. McGraw-Hill Education.

<!-- END:BIB_FOOTNOTES -->
