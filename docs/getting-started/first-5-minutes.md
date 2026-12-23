# Your First 5 Minutes in HERMES Studio

HERMES Studio is designed so you can go from cold launch to running a live 3D simulation, tweaking workstation capacities or service rates, and reading streaming queueing charts in under five minutes.

## 1. Pick a Model from the Welcome Hub

On first launch, **Welcome to HERMES Studio** presents four curated **Starter Cards** arranged in a 2×2 grid:

![HERMES Studio Welcome Hub](../assets/studio-guide/02_welcome_hub.png)

*Startup Welcome & Curated Starter Hub showing domain verification badges and the one-click 1-minute guided tour toggle.*

| Starter Card | Domain & Badge | What It Demonstrates |
| :--- | :--- | :--- |
| **4-Zone Smart Fulfillment & Vision QA Plant** | <span class="hermes-badge hermes-badge--mature">DES · V&amp;V Mature</span> | Dual receiving/shipping flow, parallel zero-pressure accumulating (ZPA) conveyors, automated vision QA station, and closed-loop rework routing |
| **M/M/c Station with Failures** | <span class="hermes-badge hermes-badge--mature">Queueing · V&amp;V Mature</span> | Multi-server parallel processing buffer with stochastic MTBF/MTTR breakdown and repair cycles + live analytical comparisons |
| **Multi-Story Airport Terminal & Baggage Claim** | <span class="hermes-badge hermes-badge--mature">DES + Crowd · V&amp;V Mature</span> | Two-level international terminal uniting continuous Social Force / CSM pedestrian flow on `1F`/`2F` with discrete security queues and baggage claim carousels |
| **Terminal Gate Compartment Fire** | <span class="hermes-badge hermes-badge--experimental">Experimental Preview · CFD</span> | Tri-paradigm preview coupling DES concourse gates, crowd evacuation, and a 3D buoyant smoke plume |

- Leave **Start 1-min tour** checked if it is your first run, then click **Open Starter** on any card.
- You can reopen the hub at any time via **File -> Welcome & Starter Hub...**, or start cleanly with **New Blank Scene** / **Open Scene...**.

## 2. Follow the 6-Step Guided Tour

When **Start 1-min tour** is active, floating speech-bubble callouts highlight each primary workspace region:

1. **Step 1 of 6 — Switch Views (`2D` / `3D` / `Flow`):** Switch between the 2D CAD floorplan, the interactive 3D physics viewport, and the visual process Flow graph.
2. **Step 2 of 6 — Run, Step & Speed:** Click **▶ Run** to compile and start live simulation streaming, click **Step** beside it for deterministic single-step inspection, or drag the bottom-right **Speed** slider (`1.00x` upward) to accelerate simulation time.
3. **Step 3 of 6 — Catalog & Outliner:** Use the left dock's **Catalog** tab to place new DES, Conveyor, Crowd, Chart, or *Experimental Preview* Fire components, or switch to **Outliner** to browse multi-floor hierarchies and live entities.
4. **Step 4 of 6 — Scene Properties & Inspector:** Click any queue, conveyor, server, or spawner in 2D/3D (or click empty canvas for **Scene Properties**) to configure capacities, stochastic service rates, speeds, or multi-level elevations in the right dock.
5. **Step 5 of 6 — Live Validation & Diagnostics:** Monitor the bottom-right **Diagnostics** pill; HERMES validates ports, flow graphs, and parameters continuously so you can click Diagnostics and jump directly to any warning before running.
6. **Step 6 of 6 — Live Charts, Console & Scripts:** Open **Charts** for real-time **SimPlot** telemetry and PNG/CSV export, **Console** for engine diagnostics, or **Scripts** to write hot-swappable `HermesAPI` hooks in Julia.

You can replay the tour later via **File -> Start 1-Minute Guided Tour**.

## 3. Two-Minute Hands-On Experiment (`M/M/c Station with Failures`)

Try this quick verification loop to see HERMES respond live:

1. From **Welcome Hub**, launch **M/M/c Station with Failures**.
2. Switch to **3D** in the top view switcher and click **▶ Run**.
3. Click **Charts** in the top-right toolbar to open the floating **SimPlot** window and watch queue length and server utilization accumulate.
4. Select the Server station in the viewport (or **Outliner**) and inspect its **Process** tab on the right:
   - Increase **Capacity / Servers** ($c$) or shorten **MTBF** (Mean Time Between Failures) vs. **MTTR** (Mean Time To Repair).
   - Toggle **▶ Run** / restart to compare steady-state **WIP** and **Cycle** readouts in the bottom KPI status bar.
5. Switch back to **2D**, drag the **Speed** slider at bottom-right to accelerate throughput, and watch the bottom-right clock (`t = ... s`) and Little's Law (`LL`) status indicator converge.

Ready to explore every tool and workflow? Learn the simulation concepts in [Learn Simulation](../concepts/index.md), browse the [HERMES Studio Reference Manual](../studio-guide/index.md), or try a full build in [Tutorials](../tutorials/index.md). Also try **`Tools -> Run Replications & CIs`** on `M/M/c Station with Failures` to run 20 random seeds in seconds with 95% Student-$t$ confidence intervals.
