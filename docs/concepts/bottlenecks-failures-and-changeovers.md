# Bottlenecks, Failures & Changeovers

Ask a plant team where the bottleneck is and two engineers will often give different answers: one points to the machine with the highest busy percentage, while another points to the station with the tallest pile of WIP in front of it. Both clues are useful, and both can mislead if upstream starvation, downstream blocking, setups, or shifts are left out.

---

## 1. Why "Working %" Alone Misleads

Consider an assembly cell fed by a fast upstream CNC mill with only a `2`-part buffer in between:

- The **CNC Mill** finishes parts rapidly, fills the tiny buffer, and then sits **`Blocked`** waiting for space downstream.
- Because the CNC is frequently blocked, its `Working %` looks low (`35%`), while a downstream **Pack Station** starves waiting on assembly (`Working % = 30%`, `Starved % = 70%`).

To avoid guessing, HERMES tracks every station's wall-clock horizon across **seven mutually exclusive states** summing to `100%` of scheduled simulation time:

| State | Meaning in Plain English | Operational Clues |
| :--- | :--- | :--- |
| **`Working`** | Actively processing an item | True value-add time |
| **`Setup`** | Tooling or product changeover in progress | Driven by Changeover Matrix or `add_setup_time!` |
| **`Wait Resource`** | Item is ready, waiting for an operator or tool from a `resource_pool` | Labor or fixture shortage |
| **`Starved`** | Station is idle because upstream supplied no work | Upstream constraint or transit delay |
| **`Blocked`** | Station finished an item, cannot discharge downstream | Downstream bottleneck or undersized buffer |
| **`Failed`** | Unplanned breakdown / repair in progress | Driven by `MTBF` / `MTTR` profiles |
| **`Off-Shift`** | Closed break or unscheduled shift window | Driven by attached `shift_schedule` |

In SimPlot's **7-State Bottleneck Breakdown** chart and in **Run Replications & CIs**, you inspect all states side by side instead of hiding starvation and blocking inside idle time.

---

## 2. Active-Period Shifting Bottleneck Detection

How does HERMES rank which station is the **Primary Bottleneck** when capacities, setups, and failures fluctuate? Following Roser's active-period bottleneck method[^roser2002], a machine acts as a system constraint whenever it is in an **active state** (working, setting up, waiting on its required resource, or repairing) rather than waiting on another machine (`Starved` or `Blocked`).

The longer a station stays continuously active without being interrupted by starvation or blocking, the more downstream and upstream stations end up constrained by it. HERMES computes each station's **Active Fraction** and uninterrupted active-period dominance to flag the **Primary Bottleneck** automatically across replications.

---

## 3. Failures: Operating Time vs. Calendar Time

Not every breakdown happens at the same clock rate[^hopp2011]:

- **Operating Time (`operating_time`):** Wear-and-tear accrues **only while the station is actively working** (for example, spindle bearings wearing over cutting hours). Clock stops during `Starved`, `Blocked`, and `Off-Shift`. This is the default for new stations in HERMES.
- **Calendar Time (`calendar_time`):** Elapsed wall-clock time regardless of whether the machine was busy (useful for facility power events or scheduled inspections).
- **Cycle Count (`cycle_count`):** Triggered after a fixed number of completed parts (for example, replacing a welding tip every `50` cycles).

With constant or average failure and repair durations $\mathrm{MTBF}$ and $\mathrm{MTTR}$, steady-state availability $A$ follows $\eqref{eq:c02-avail}$:

\begin{equation}
A = \frac{\mathrm{MTBF}}{\mathrm{MTBF} + \mathrm{MTTR}} \label{eq:c02-avail}
\end{equation}

When a failure interrupts a job mid-cycle, HERMES lets you choose per failure profile:
- **`preempt_resume`:** Freeze the part at its remaining work fraction, finish the repair, and resume where it left off (most machining/assembly tasks).
- **`preempt_restart`:** Scrap or restart work from zero upon repair (curing ovens, sensitive chemical baths).
- **`finish_current`:** Allow the current cycle to finish before taking the machine down for maintenance (cycle-count tool changes).

---

## 4. Sequence-Dependent Changeovers

Switching a CNC mill from product `A` to `B` may require swapping fixtures (`3.0 s`), whereas repeating `A -> A` requires `0 s`. In HERMES Studio (**Inspector -> Rules -> Sequence-Dependent Changeover Matrix**):

- Set the **Attribute Key** (typically `sku` or `family`).
- Define transition rows such as `__init__ -> A` (cold start setup if **Charge setup on first part** is enabled), `A -> B`, `B -> C`, and wildcard fallback `* -> *`.
- Compare two scenarios directly in Studio: tiny lot sizes (`A, B, C, A, B, C`) waste capacity in `Setup %`, whereas grouped batches (`A, A, B, B, C, C`) cut setups at the cost of higher upstream staging WIP[^hopp2011].

---

## 5. Shift Calendars

Real plants take meal breaks and run multi-shift schedules. Attaching a **Shift Schedule** (`shift_schedule`) element to sources, servers, resource pools, or transporters enforces recurring `work` and `break` windows with either `preempt_resume` (resume the interrupted job cleanly after break) or `finish_current` (complete the active job before clocking out).

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^roser2002]: Roser, Christoph and Nakano, Masaru and Tanaka, Minoru (2002). *Shifting Bottleneck Detection*. Proceedings of the 2002 Winter Simulation Conference (WSC 2002), pp. 1079–1086. [DOI: 10.1109/WSC.2002.1166360](https://doi.org/10.1109/WSC.2002.1166360)
[^hopp2011]: Hopp, Wallace J. and Spearman, Mark L. (2011). *Factory Physics*. Waveland Press.

<!-- END:BIB_FOOTNOTES -->
