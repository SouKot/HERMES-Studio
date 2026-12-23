# Tutorial 3: Coupled Crowd Egress & Security Gate (`SimCrowd` + `SimDES`)

<span class="hermes-badge hermes-badge--mature">Multi-Paradigm · SimCrowd + SimDES</span>
<span class="hermes-badge hermes-badge--community">Estimated Time: ~25 min</span>

Combine continuous microscopic **pedestrian crowd simulation** (`SimCrowd` Collision-Free Speed Model `:csm_v3`) with a discrete-event **`Hybrid Doorway / Gate`** (`hybrid_gate`) at a constricted `1.0 m` security bottleneck — comparing throttled turnstile throughput against an emergency unlatched surge, verified against RiMEA Test 4[^rimea2016] and Fruin Level-of-Service[^fruin1971] physics *(new to Macro/Meso/Micro crowd modeling or RiMEA/Fruin terms? See the [Pedestrian Simulation Primer](../verification/crowd-verification.md#crowd-primer))*.

## Downloads & Prerequisites

- **Starter Pack:** [t03_terminal_starter.scenespec.json](../assets/tutorials/t03_terminal_starter.scenespec.json) *(contains concourse floor slab, 100-passenger wave spawner, left/right constriction partitions, and `ExitGoal_Exterior`)*
- **Completed Reference:** [t03_terminal_completed.scenespec.json](../assets/tutorials/t03_terminal_completed.scenespec.json)
- **Prerequisite:** Tutorials 1–2 and [Material Handling & Networks](../concepts/material-handling-and-networks.md) recommended, plus basic familiarity with the 2D/3D/Flow views, CAD Zones, and `Labels (L)` ([Workspaces & Viewports](../studio-guide/workspace-and-viewports.md)).

## Multi-Paradigm Coupling Architecture

```mermaid
flowchart LR
    SPAWN["CrowdSpawner_Concourse (100 Pax, v0 ~ N(1.33, 0.26) m/s)"] -->|"SimCrowd Continuous Walking"| GATE["HybridGate_Security (1.0 m Aperture)"]
    GATE -->|"Normal: 0.57 p/s -> Unlatch at t=30 s: 1.80 p/s"| EXIT["ExitGoal_Exterior"]
    GATE -. "Flow Scope + Telemetry" .-> CHART["Chart_Egress (Throughput & LOS)"]
```

## Governing Crowd Flow Equation

Across a constricted bottleneck of effective width $b_{\mathrm{eff}}$ (here $1.0\,\mathrm{m}$), specific pedestrian flow $J_s$ ($\mathrm{ped/(m\cdot s)}$) couples local density $\rho$ and Weidmann walking speed[^weidmann1993] $v(\rho)$ in $\eqref{eq:t03-flow}$:

\begin{equation}
J = b_{\mathrm{eff}} \cdot J_s(\rho) = b_{\mathrm{eff}} \cdot \rho \cdot v(\rho) \label{eq:t03-flow}
\end{equation}

- **Throttled Turnstile Mode ($t < 30\,\mathrm{s}$):** Discrete gate service time `1.75 s` caps throughput at $1 / 1.75 \approx 0.57\,\mathrm{ped/s}$, building an upstream queue inside Fruin LOS D–E waiting density.
- **Unlatched Emergency Surge ($t \ge 30\,\mathrm{s}$):** Unlatching switches gate service to `0.55 s` ($\approx 1.80\,\mathrm{ped/s}$), matching physical $1.0\,\mathrm{m}$ aperture specific capacity ($\eqref{eq:t03-flow}$) and clearing all 100 passengers well inside the $150\,\mathrm{s}$ horizon.

---

## Step-by-Step Instructions

=== "1. Inspect Concourse Geometry & Crowd Parameters"

    1. Open [t03_terminal_starter.scenespec.json](../assets/tutorials/t03_terminal_starter.scenespec.json) via **File -> Open Scene...**.
    2. Click empty canvas and inspect **Scene Properties**:
       - `Mode`: `hybrid`
       - Crowd model: `CSM` (Weidmann/Seyfried calibrated `:csm_v3`)
       - `pedestrian_profiles`: `Standard Terminal Passenger` with desired free-flow speed $v_0 \sim \mathcal{N}(1.33, 0.26)\,\mathrm{m/s}$ and body radius `0.25 m`.
    3. Click **`2D`** and **`3D`** to verify the `20 × 12 m` `WalkableRoom_Concourse` slab and the `1.0 m` aperture at `X = 6.0 m`, `Y = 4.5–5.5 m` between `ObstacleWall_LeftConstriction` and `ObstacleWall_RightConstriction`.

=== "2. Insert `Hybrid Doorway / Gate` in the Aperture"

    1. In the left **Catalog** dock under **Hybrid & Multi-Paradigm**, select **`Hybrid Doorway / Gate`** (`hybrid_gate`) and place it cleanly inside the wall gap at `(X = 6.0, Y = 4.5, Z = 0.0)`.
    2. Rename (`++f2++`) it to `HybridGate_Security` and configure in **Process** / **Geometry**:
       - `Dimensions`: `1.0 × 1.0 × 2.0 m` (matching the `1.0 m` gap between partitions)
       - `Aperture Width`: `1.0 m`
       - `Normal Service Time`: `1.75 s` (`target_flow_normal = 0.57 p/s`)
       - `Emergency Service Time`: `0.55 s` (`target_flow_emergency = 1.80 p/s`)
       - `Alarm Unlatch Time`: `30.0 s`
    3. *(Optional 3D fine-tuning)* Switch to **`3D`**, select `HybridGate_Security`, and press **`++w++`** or **`++r++`** to verify its alignment with the left and right partition walls.

=== "3. Re-Wire Flow & Inspect `Flow` View"

    1. Delete the placeholder direct connection between `CrowdSpawner_Concourse` and `ExitGoal_Exterior`.
    2. Wire through the checkpoint:
       - `CrowdSpawner_Concourse` (`flow_out`) → `HybridGate_Security` (`flow_in`)
       - `HybridGate_Security` (`flow_out`) → `ExitGoal_Exterior` (`crowd_in`)
    3. Drop a **Instrumentation & Scopes -> `Chart Station`** (`Chart_Egress`) to stream bottleneck flow telemetry.
    4. Switch to **`Flow`** in the top view bar to inspect the 3-node itinerary (`Concourse Arrival` -> `Security Gate` -> `Airside Exit`) and **Concourse Movement Scope**.

=== "4. Run in 3D & Verify Transition at `t = 30 s`"

    1. Switch to **`3D`**, click **▶ Run**, and open **`Charts`**.
    2. Watch the first 30 seconds: pedestrians queue smoothly ahead of the `1.0 m` partition (no ghost wall clipping; human-scale walking animations turn dynamically to seek open space) while gate outflow holds steady near `0.57 p/s`.
    3. Past `t = 30.0 s`, observe the gate unlatch surge step up cleanly toward `1.77–1.80 p/s` as upstream density dissipates and all 100 passengers exit cleanly through `ExitGoal_Exterior`.

---

## Checkpoint Verification Table

| Checkpoint | Target / Expected Range | Physical Standard |
| :--- | :--- | :--- |
| **Pre-Unlatch Flow ($t < 30\,\mathrm{s}$)** | `~0.57 ped/s` (within `±15%`) | Normal turnstile metering |
| **Post-Unlatch Flow ($t \ge 30\,\mathrm{s}$)** | `~1.6–1.8 ped/s` surge | $\eqref{eq:t03-flow}$ 1.0 m aperture specific capacity |
| **100% Egress Clearance Time** | `~82–95 s` (`0` stuck agents by `150 s`) | RiMEA Test 4[^rimea2016] & Fruin LOS[^fruin1971] |

*(Compare directly with [t03_terminal_completed.scenespec.json](../assets/tutorials/t03_terminal_completed.scenespec.json) — or open `2. RiMEA Test 4 Bottleneck & Gate Unlatch` from the **Examples** menu to inspect the built-in Verification Dossier table variant.)*

## Challenges to Try Next

1. **Widen the Aperture:** Move the two `ObstacleWall` partitions apart to create a `2.0 m` aperture (`dimensions = [1.0, 2.0, 2.0]` on the gate) and verify how specific flow $J_s = J / b_{\mathrm{eff}}$ in $\eqref{eq:t03-flow}$ scales clearance time.
2. **Add a Verification Dossier Table:** Add a **`Data Table & Schedule (FIDS)`** element, open **Tools -> Verification Dossier Builder**, create rows for pre-alarm flow, surge flow, and 100% clearance `<= 95 s`, and click **`📄 Export MD`**.

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^rimea2016]: RiMEA e.V. (2016). *Guideline for Microscopic Evacuation Analysis (RiMEA Directive 3.0.0)*. Richtlinie für Mikroskopische Entfluchtungsanalysen. [https://rimea.de](https://rimea.de)
[^fruin1971]: Fruin, John J. (1971). *Pedestrian Planning and Design*. Metropolitan Association of Urban Designers and Environmental Planners.
[^weidmann1993]: Weidmann, Ulrich (1993). *Transporttechnik der Fussgänger: Transporttechnische Eigenschaften des Fussgängerverkehrs (Literaturauswertung)*. ETH Zürich, Vol. 90. [DOI: 10.3929/ethz-a-000687810](https://doi.org/10.3929/ethz-a-000687810)

<!-- END:BIB_FOOTNOTES -->
