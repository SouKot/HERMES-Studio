# Material Handling & Networks: Conveyors, Paths & Crowds

Choosing the wrong transport abstraction makes a model both slow and unrealistic. A classic trap is forcing pedestrians through discrete slot conveyors or steering forklifts through a continuous crowd simulator. HERMES Studio gives you four clean physical paradigms so each element uses the lightest, most accurate physics.

---

## 1. Quick Decision Matrix

| What Is Moving? | Real Behavior | Correct HERMES Tool | Why It Fits |
| :--- | :--- | :--- | :--- |
| Cartons, totes, blanks along fixed belts | One-dimensional tracks, photo-eye blocking, gap pitch | **Conveyor (`conveyor`)** | Exact belt speed, zero-pressure zone accumulation, indexing pulses |
| Carts, AGVs, forklifts, walking operators | Fixed aisles, intersections, 1-way loops, shortest paths | **Path Network + Transporter / Resource Pool** | Fast $O(V^2)$ / Dijkstra-A* routing, edge weights, blocking rules, driver seizure |
| Pallets stored in 3D warehouse bays | Slotted bays/levels/depth with FIFO or ABC retrieval | **Storage Rack (`storage_rack`)** | Addressable `(bay, level, depth)` coordinates and utilization tracking |
| Passengers, visitors, evacuees in open rooms | Two-dimensional collision avoidance, density slowing | **SimCrowd (`crowd_spawner`, `walkable_area`)** | Calibrated Social-Force / TTC speed-density physics[^weidmann1993][^seyfried2005] |

---

## 2. Three Conveyor Modes

Every `conveyor` lets you switch among three physical behaviors in the **Process** tab:

1. **`free_flow` (Belt / Continuous):** The whole belt stops together if the lead item reaches the outlet and cannot discharge downstream. Spacing between items stays frozen whenever the belt halts.
2. **`accumulating` (Zero-Pressure Accumulating, ZPA):** When the outlet blocks, the lead item stops while trailing items continue moving forward until each sits at minimum spacing (`pitch + min_gap`) behind the item ahead.
3. **`indexing` (Stepper / Walking Beam):** Items advance in synchronous discrete steps (`step_interval_s`), shifting one slot per pulse unless the outlet blocks.

For accumulating conveyors, maximum steady discharge rate $R_{\max}$ depends on belt speed $v$, product pitch $p$, and minimum inter-item gap $g$ as shown in $\eqref{eq:c03-conv}$:

\begin{equation}
R_{\max} = \frac{v}{p + g} \label{eq:c03-conv}
\end{equation}

Look at how clean that relationship is: increasing minimum gap $g$ reduces peak discharge rate immediately, and the Conveyor Lab models in `Examples` verify $\eqref{eq:c03-conv}$ step by step.

---

## 3. Fixed Path Networks, Entity Docking & Fleets

Mobile assets in factories and warehouses follow marked floor aisles rather than wandering arbitrarily through workstations:

- **Path Network (`path_network`):** A directed graph of nodes and edges supporting both **1-way (`1W`)** loops and **2-way (`2W`)** aisles. You can inspect or toggle every link in the **Connectivity Matrix**, block/unblock congested aisle nodes live, and compute shortest travel times automatically via Dijkstra / A*.
- **Entity Access Faces & Rigid Docks (`follow_entity`):** Snap a network node onto an entity's North, South, East, or West access face (`flow_in` / `flow_out`). Moving the rack or machine moves its docked nodes automatically, and vehicles approach at the configured `approach_yaw_rad` orientation.
- **Automatic vs. Manual Transporters (`transporter`):**
  - **`:automatic` (AGVs / AMRs):** Dispatch themselves along an assigned `path_network`, track travel distance, and optionally manage battery depletion and charging trips.
  - **`:manual` (Forklifts / Tuggers):** Cannot roll until they seize a qualified driver from a linked **`resource_pool`**. While driving loaded or empty, both the vehicle and the human operator are committed, exposing realistic double-resource bottlenecks cleanly in **Run Replications & CIs**.

---

## 4. Storage Racks vs. Queues

Use a **Queue** when ordering (`FIFO`, `LIFO`, `Priority`) matters but exact 3D shelf addresses do not. Use a **Storage Rack (`storage_rack`)** whenever you care about `(bay, level, depth)` geometry, finite 3D pallet slots, selective vs. double-deep access, or SKU zone allocation (`ABC` putaway near the shipping dock vs. generic high bays).

---

## 5. Continuous Crowds & Hybrid Handoffs

Use **SimCrowd** when people move freely across wide concourses, doorways, and stairs where local pedestrian density slows walking speed[^weidmann1993][^karamouzas2014]. When passengers reach a discrete service point (check-in desk, security lane, baggage carousel), a **Transfer Station** or **Hybrid Gate** couples continuous crowd agents seamlessly with exact discrete-event servers.

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^weidmann1993]: Weidmann, Ulrich (1993). *Transporttechnik der Fussgänger: Transporttechnische Eigenschaften des Fussgängerverkehrs (Literaturauswertung)*. ETH Zürich, Vol. 90. [DOI: 10.3929/ethz-a-000687810](https://doi.org/10.3929/ethz-a-000687810)
[^seyfried2005]: Seyfried, Armin and Steffen, Bernhard and Klingsch, Wolfram and Boltes, Maik (2005). *The Fundamental Diagram of Pedestrian Movement Revisited*. Journal of Statistical Mechanics: Theory and Experiment, Vol. 2005(10), pp. P10002. [DOI: 10.1088/1742-5468/2005/10/P10002](https://doi.org/10.1088/1742-5468/2005/10/P10002)
[^karamouzas2014]: Karamouzas, Ioannis and Skinner, Brian and Guy, Stephen J. (2014). *Universal Power Law Governing Pedestrian Interactions*. Physical Review Letters, Vol. 113(23), pp. 238701. [DOI: 10.1103/PhysRevLett.113.238701](https://doi.org/10.1103/PhysRevLett.113.238701)

<!-- END:BIB_FOOTNOTES -->
