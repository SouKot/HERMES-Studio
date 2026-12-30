# Simulation in 15 Minutes: An Overarching Introduction

If you have never built a factory, warehouse, or terminal simulation before, start here. In roughly 15 minutes you will understand the mental model behind **discrete-event simulation (DES)**, why waiting lines behave nonlinearly, and how every physical system maps onto a handful of blocks in HERMES Studio.

---

## 1. Why Events Beat Fixed Time Ticks

Imagine modeling a machine shop over an 8-hour shift (`28,800 s`). Nothing interesting happens every millisecond while a CNC spindle cuts a block for `45 s`. What actually changes system state are **discrete events**[^banks2010]:

- A raw blank arrives from the supplier (`arrival`).
- A machine finishes a part (`service_complete`).
- A conveyor sensor clears (`downstream_free`) or a tool breaks (`failure`).

Instead of advancing a clock by tiny fixed increments (`dt = 0.01 s`) and checking thousands of idle frames, a discrete-event engine maintains a **Future Event List (FEL)** sorted by timestamp. It jumps straight from event $k$ at time $t_k$ to event $k+1$ at time $t_{k+1}$, executing exact transitions in microseconds.

```mermaid
flowchart LR
    FEL["Future Event List (sorted timestamps)"] -->|"Pop earliest event t_k"| HANDLER["Execute transition (arrival / finish / breakdown)"]
    HANDLER -->|"Schedule next event(s)"| FEL
    HANDLER -->|"Record exact state duration"| STATS["7-State Stats & KPIs"]
```

When you watch 3D parts glide smoothly in HERMES Studio, `SimDES` handles the exact discrete event calendar underneath while Godot interpolates visual motion between timestamps.

!!! note "Continuous Space When Needed"
    Free-roaming pedestrians in an airport concourse (`SimCrowd`) and 3D smoke plumes (`SimFluid`) evolve continuously across 2D/3D space rather than along fixed slots, so HERMES steps those domains at small physical timesteps and synchronizes them automatically with DES events.

---

## 2. Six Building Blocks Describe Almost Any Line

Before picking parameters or writing scripts, break any operational facility into six questions:

| Question | Real-World Example | HERMES Studio Block |
| :--- | :--- | :--- |
| **Where do items enter?** | Delivery trucks, order releases, raw blanks | **Source / Infeed** (`source`) |
| **Where do items wait?** | Pallets on a staging floor, WIP carts | **Queue / Staging Buffer** (`queue`) |
| **What transforms or inspects them?** | CNC mill, assembly cell, vision QC station | **Server / Assembly Station** (`server`) |
| **What moves items mechanically?** | Roller conveyors, accumulating lanes, AGVs, forklifts | **Conveyor** (`conveyor`), **Path Network**, **Transporter** |
| **What scarce labor or tooling is shared?** | Operators, certified forklift drivers, maintenance techs | **Resource Pool** (`resource_pool`) |
| **Where do finished items leave?** | Outbound trailers, finished warehouse, scrap bin | **Sink / Discharge** (`sink`) |

Additional specialized blocks in the catalog, such as **Shift Schedule**, **Combiner** (packing/palletizing), **Separator** (unpacking/dismantling), **Diverter** (branching/sorting — see [Queue vs. Diverter](../studio-guide/catalog-and-components.md#queue-vs-diverter)), and **Storage Rack**, simply compose these same flow semantics.

---

## 3. Why Queues Explode Below 100% Utilization

A common spreadsheet mistake goes like this: *"Our assembly station takes `2.8 s` per part, and parts arrive every `3.0 s` on average. Since $2.8 / 3.0 = 93.3\%$ is under 100%, there will be no backup."*

In reality, queues grow dramatically whenever arrival intervals or work times vary (random breakdowns, mixed part types, delayed shipments). Consider **Kingman's VUT approximation**[^hopp2011] for a single-server queue in $\eqref{eq:c01-kingman}$:

\begin{equation}
W_q \approx \underbrace{\left(\frac{c_a^2 + c_s^2}{2}\right)}_{\text{Variability } V} \cdot \underbrace{\left(\frac{\rho}{1 - \rho}\right)}_{\text{Utilization } U} \cdot \underbrace{\tau}_{\text{Mean Service Time } T} \label{eq:c01-kingman}
\end{equation}

Here $\rho = \lambda \tau$ is the traffic intensity (utilization fraction between `0` and `1`), $\tau$ is mean service time, and $c_a, c_s$ are coefficients of variation (standard deviation divided by mean) of arrivals and service times. Look at the factor $\rho / (1 - \rho)$:

- At $\rho = 0.50$ (`50%` busy), $\rho / (1 - \rho) = 1.0$.
- At $\rho = 0.80$ (`80%` busy), $\rho / (1 - \rho) = 4.0$ (four times longer wait!).
- At $\rho = 0.95$ (`95%` busy), $\rho / (1 - \rho) = 19.0$ (nearly twenty times longer wait!).

Variability multiplies with utilization. Zero-variability spreadsheets miss that explosion completely; simulation captures it naturally[^kleinrock1975].

---

## 4. Little's Law: Your Built-In Sanity Check

In any stable system (no unbounded pile-ups over long runs), **Little's Law**[^kleinrock1975] links three fundamental quantities in $\eqref{eq:c01-little}$:

\begin{equation}
L = \lambda W \label{eq:c01-little}
\end{equation}

- $L$: average number of items inside the system (**WIP**, in entities).
- $\lambda$: long-run throughput rate leaving/entering the system (**Rate**, in `entities/s`).
- $W$: average total time an item spends from entry to exit (**Cycle / Sojourn Time**, in `s`).

**Practical consequence:** You cannot cut lead time $W$ without either lowering Work-In-Process $L$ or raising true bottleneck throughput $\lambda$. If a supervisor piles extra inventory in front of a constrained machine (`L` doubles while `lambda` stays fixed at the bottleneck rate), lead time `W` must double!

Inside HERMES Studio, the bottom status strip monitors $L$, $\lambda$, and $W$ continuously and flashes `LL: CONVERGED` once empirical $L$ agrees closely with $\lambda W$.

---

## 5. Build Graphically First, Add Julia Hooks Only When Needed

Most real models in HERMES Studio require **zero programming**:

1. Drag blocks from the left **Catalog**, connect green flow ports on the **2D** canvas, and configure times, shifts, failure rules, and routing weights in the right **Inspector**.
2. Switch to **3D** (`F` to frame all) and press **▶ Run** to verify items move physically as expected.
3. Open **Charts** (`SimPlot`) or **Tools -> Run Replications & CIs** to measure steady-state KPIs with confidence intervals.

When a system calls for custom order attributes, dynamic batch logic, multi-queue dispatch rules, or custom SLA metrics, click **`+ New Function`** in any element's **Hooks** tab to open **Script Studio** and bind a concise `Call Function` Julia snippet with live **`Dry-Run`** checking and `Ctrl+S` hot-swap.

## Next Step

Read [Bottlenecks, Failures & Changeovers](bottlenecks-failures-and-changeovers.md) to learn how HERMES decomposes machine time into seven states, or jump directly into [Tutorials](../tutorials/index.md).

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^banks2010]: Banks, Jerry and Carson, John S. and Nelson, Barry L. and Nicol, David M. (2010). *Discrete-Event System Simulation*. Pearson.
[^hopp2011]: Hopp, Wallace J. and Spearman, Mark L. (2011). *Factory Physics*. Waveland Press.
[^kleinrock1975]: Kleinrock, Leonard (1975). *Queueing Systems, Volume I: Theory*. Wiley-Interscience. [https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101](https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101)

<!-- END:BIB_FOOTNOTES -->
