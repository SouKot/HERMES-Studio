# Verification, Validation & Accuracy Hub

HERMES follows a strict, transparent engineering standard: **every analytical claim is backed by automated test suites, closed-form equations, published empirical benchmarks, and explicit scope boundaries.**

Rather than claiming blanket validation across unfinished solvers, this dossier separates **V&V Mature** engines, **Verified Integration** surfaces, and **Experimental Preview** capabilities so safety and operations engineers know exactly what each domain is certified to deliver.

## Three-Tier Validation Maturity Matrix

**How to read this table:** Each row summarizes one simulation subsystem (`Suite / Domain`): **Evidence Summary** lists the automated test coverage and verified invariants; **Key Standards & Literature** points to the governing external theory or code; **Maturity** classifies release readiness (`V&V Mature` = production verified, `Verified Integration` = schema & cross-module tested, `Experimental Preview` = active R&D, not for statutory sign-off); and **Dossier** links to the full verification evidence.

| Suite / Domain | Evidence Summary | Key Standards & Literature | Maturity | Dossier |
| :--- | :--- | :--- | :--- | :--- |
| **`SimDES.jl` Queueing, Conveyors & PDES** | `94.7%` `src/` coverage in public CI; `DES-S-01..08` & `DES-M-01..07` analytical queueing checks; ZPA conveyor gap/blocking invariants; exact `SerialDESEngine == ConservativePDESEngine` parity | Kleinrock[^kleinrock1975], Jackson[^jackson1957], Cobham[^cobham1954], Chandy & Misra[^chandy1979], Law[^law2015] | <span class="hermes-badge hermes-badge--mature">V&amp;V Mature</span> | [DES Verification](des-verification.md) |
| **`SimCrowd` Pedestrian Dynamics** | **`58/58 MUST`** automated checks (`0` failures), `3,104/3,104` package tests; 4 Tier-1 micro (`:csm_v3`, `:ttc`, `:gcf`, `:sfm_viscous`) + 2 Tier-1 meso (`:fmm`, `:mlecm`); `7.3%` Weidmann FD error & `R² = 0.994` Seyfried fit; `0.0 m` CUDA–CPU parity for `:mlecm` & 4 Tier-1 models | Weidmann[^weidmann1993], Seyfried[^seyfried2005], Karamouzas[^karamouzas2014], Zhang[^zhang2012], RiMEA[^rimea2016], IMO 1533[^imo2016], ISO 20414[^iso20414] | <span class="hermes-badge hermes-badge--mature">V&amp;V Mature</span> | [Crowd V&amp;V](crowd-verification.md) |
| **Hybrid Co-Simulation & `HermesAPI`** | Deterministic `SimVizSceneSpec v1.0.0` schema validator; `279` versioned catalog helpers; AST Safe Mode policy; coupled DES turnstile + crowd egress integration | Law[^law2015], ISO 20414[^iso20414] | <span class="hermes-badge hermes-badge--verified">Verified Integration</span> | [Tutorial 3](../tutorials/03-coupled-crowd-des-terminal.md) |
| **`SimFluid` 3D Fire & Smoke CFD** | Prototype Low-Mach Navier–Stokes + Deardorff LES solver with Cleary spot smoke detector lag & Steckler doorway / open-plume twin diagnostics | Steckler[^steckler1982], Cleary[^cleary2000], Jin[^jin1978], Purser[^purser2016], NIST FDS Guide[^mcgrattan2024fds] | <span class="hermes-badge hermes-badge--experimental">Experimental Preview</span> | [Experimental Fire Scope](experimental-fire-scope.md) |

!!! tip "New to These Domains? Where to Start"
    Each verification dossier begins with a self-contained primer written for engineers new to that domain's terminology:

    - **Pedestrian & Evacuation Modeling:** [Macro / Meso / Micro / Projection Primer & Standards Glossary](crowd-verification.md#crowd-primer)
    - **Discrete-Event & Queueing Theory:** [Kendall Notation, PASTA, ZPA & PDES Quick-Guide](des-verification.md#des-primer)
    - **Fire & Smoke CFD:** [Low-Mach LES, Cleary, Jin & Purser Terminology Guide](experimental-fire-scope.md#fire-cfd-primer)

!!! warning "Experimental Preview Scope (`SimFluid`)"
    `SimFluid` is included in HERMES Studio as an **Experimental Preview**. Multi-material wall heat conduction, `.fds` input import, extended fuel chemistry, and a full public open NIST FDS 6.11.1 comparison suite are scheduled for `v0.5+` before production fire-engineering sign-off. See [Experimental Fire Scope](experimental-fire-scope.md) for exact verified capabilities and open physical gaps.

## Three-Domain Coupling Matrix (`SimDES` · `SimCrowd` · `SimFluid`) {#coupling-matrix}

HERMES supports co-simulation across discrete-event logistics, continuous pedestrian crowds, and fire/smoke CFD. Because each domain pair currently offers a different level of physical feedback, the matrix below documents **exactly what is coupled at runtime today** vs. what remains one-way or on the roadmap.

**How to read this table:** Each row describes one domain interface (**Domain Pair**). **Coupling Mode** states whether feedback flows one way or bidirectionally, **Maturity** shows the verification tier, and **What Is Actually Coupled Today** lists the implemented runtime data/event channels alongside explicit boundaries.

| Domain Pair | Coupling Mode | Maturity | What Is Actually Coupled Today | Details |
| :--- | :--- | :--- | :--- | :--- |
| **`SimDES ↔ SimCrowd`** | **Full 2-Way** | <span class="hermes-badge hermes-badge--mature">Verified Integration</span> | Pedestrians convert into discrete entities and return via `hybrid_portal`, block/release at `hybrid_gate`, pair with discrete cargo at `transfer_station`, and dynamically adjust `FMM` / `MLECM` crowd navigation costs from live DES queue occupancy and gate states. | [Tutorial 3](../tutorials/03-coupled-crowd-des-terminal.md) |
| **`SimDES ↔ SimFluid`** | **2-Way Event & Boundary** | <span class="hermes-badge hermes-badge--experimental">Experimental Preview</span> | `virtual_detector` probes (Cleary smoke-entry lag, thermocouples, heat links) fire `on_detector_trip!` into `SimDES` / `controller_plc`; DES schedules, `controller_plc` logic, and `HermesAPI` hooks dynamically toggle `fluid_vent` dampers, exhaust fans, and fire-door CFD wall masks. | [Experimental Fire Scope](experimental-fire-scope.md) |
| **`SimCrowd ↔ SimFluid`** | **1-Way Default · Opt-In Weak Thermodynamic 2-Way** | <span class="hermes-badge hermes-badge--experimental">Experimental Preview</span> | **Default (`enable_two_way = false`):** **1-way (`SimFluid → SimCrowd`)** Jin/Fridolf optical smoke slowdown and Purser ISO 13571 FED (`CO`, `CO2` hyperventilation, `O2` hypoxia, convective heat).<br>**Opt-in (`enable_two_way = true`):** **Weak thermodynamic 2-way (`SimCrowd → SimFluid`)** scatters per-agent metabolic heat (`120 W`) and exhaled $\text{CO}_2$ (`0.008 g/s`) into the CFD grid.<br>**Not yet implemented:** Strong aerodynamic/geometric blockage (doorway choking, porosity $\phi < 1$, bluff-body drag, wake mixing, or $\text{O}_2$ inhalation sink). | [Weak 2-Way Setup &amp; Pitfalls](experimental-fire-scope.md#weak-two-way-coupling) |

## Verification Pillars

<div class="grid cards" markdown>

-   **Mathematical Formulations**

    ---

    Complete numbered AMS governing equations covering queueing theory, ZPA conveyor kinematics, pedestrian steering/continuum solvers, and *Experimental Preview* fire/smoke transport.

    [:octicons-arrow-right-24: Mathematical Formulations](math-formulations.md)

-   **`SimDES.jl` Analytical & PDES Dossier**

    ---

    Analytical test scorecards (`DES-S-01..08`, `DES-M-01..07`), PASTA-correct `SimStats` accumulators, ZPA accumulation invariants, and bit-for-bit Conservative PDES determinism.

    [:octicons-arrow-right-24: DES Verification](des-verification.md)

-   **`SimCrowd` Evacuation & V&V Scorecard**

    ---

    `58/58 MUST` certification matrix across 11 pedestrian models, Weidmann/Seyfried/Zhang empirical fits, RiMEA `T1–T15`, IMO 1533, ISO 20414 10-seed confidence intervals, and certified vs. forbidden stacks.

    [:octicons-arrow-right-24: Crowd Verification](crowd-verification.md)

-   **Reproducible Benchmarks**

    ---

    Standalone `SimDES.jl` vs. `SimPy` scripts you can execute locally on your workstation alongside measured `1k -> 50k` CPU vs. RTX 3070 GPU crowd scaling tables.

    [:octicons-arrow-right-24: Benchmark Suite](../benchmarks/index.md)

</div>

## Exporting Audit Evidence in HERMES Studio

Every Studio build ships with the **Verification Dossier Builder** (`Tools -> Verification Dossier` or CLI `--verify-only`) described in the [Verification Dossier Builder Guide](../studio-guide/verification-dossier-builder.md). From any saved `.scenespec.json` model, you can export:

1. Exact solver configuration hashes, RNG seeds, and time-step parameters.
2. Live queueing overlays comparing simulated $L$, $W_q$, $W$, and $\rho$ against closed-form analytical curves.
3. Multi-seed Student-$t$ 95% confidence bounds for total evacuation time ($\text{TET}$) and ASET/RSET tenability margins per ISO 20414[^iso20414].

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^kleinrock1975]: Kleinrock, Leonard (1975). *Queueing Systems, Volume I: Theory*. Wiley-Interscience. [https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101](https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101)
[^jackson1957]: Jackson, James R. (1957). *Networks of Waiting Lines*. Operations Research, Vol. 5(4), pp. 518–521. [DOI: 10.1287/opre.5.4.518](https://doi.org/10.1287/opre.5.4.518)
[^cobham1954]: Cobham, Alan (1954). *Priority Assignment in Waiting Line Problems*. Journal of the Operations Research Society of America, Vol. 2(1), pp. 70–76. [DOI: 10.1287/opre.2.1.70](https://doi.org/10.1287/opre.2.1.70)
[^chandy1979]: Chandy, K. Mani and Misra, Jayadev (1979). *Distributed Simulation: A Case Study in Design and Verification of Distributed Programs*. IEEE Transactions on Software Engineering, Vol. SE-5(5), pp. 440–452. [DOI: 10.1109/TSE.1979.230182](https://doi.org/10.1109/TSE.1979.230182)
[^law2015]: Law, Averill M. (2015). *Simulation Modeling and Analysis*. McGraw-Hill Education.
[^weidmann1993]: Weidmann, Ulrich (1993). *Transporttechnik der Fussgänger: Transporttechnische Eigenschaften des Fussgängerverkehrs (Literaturauswertung)*. ETH Zürich, Vol. 90. [DOI: 10.3929/ethz-a-000687810](https://doi.org/10.3929/ethz-a-000687810)
[^seyfried2005]: Seyfried, Armin and Steffen, Bernhard and Klingsch, Wolfram and Boltes, Maik (2005). *The Fundamental Diagram of Pedestrian Movement Revisited*. Journal of Statistical Mechanics: Theory and Experiment, Vol. 2005(10), pp. P10002. [DOI: 10.1088/1742-5468/2005/10/P10002](https://doi.org/10.1088/1742-5468/2005/10/P10002)
[^karamouzas2014]: Karamouzas, Ioannis and Skinner, Brian and Guy, Stephen J. (2014). *Universal Power Law Governing Pedestrian Interactions*. Physical Review Letters, Vol. 113(23), pp. 238701. [DOI: 10.1103/PhysRevLett.113.238701](https://doi.org/10.1103/PhysRevLett.113.238701)
[^zhang2012]: Zhang, Jun and Klingsch, Wolfram and Schadschneider, Andreas and Seyfried, Armin (2012). *Ordering in Bidirectional Pedestrian Flows and Its Influence on the Fundamental Diagram*. Journal of Statistical Mechanics: Theory and Experiment, Vol. 2012(02), pp. P02002. [DOI: 10.1088/1742-5468/2012/02/P02002](https://doi.org/10.1088/1742-5468/2012/02/P02002)
[^rimea2016]: RiMEA e.V. (2016). *Guideline for Microscopic Evacuation Analysis (RiMEA Directive 3.0.0)*. Richtlinie für Mikroskopische Entfluchtungsanalysen. [https://rimea.de](https://rimea.de)
[^imo2016]: International Maritime Organization (2016). *MSC.1/Circ.1533: Revised Guidelines on Evacuation Analysis for New and Existing Passenger Ships*. IMO.
[^iso20414]: International Organization for Standardization (2020). *ISO 20414:2020 Fire Safety Engineering — Verification and Validation Protocol for Building Fire Evacuation Models*. ISO. [https://www.iso.org/standard/67943.html](https://www.iso.org/standard/67943.html)
[^steckler1982]: Steckler, Kenneth D. and Quintiere, James G. and Rinkinen, William J. (1982). *Flow Induced by Fire in a Compartment*. National Bureau of Standards (NIST), NBSIR 82-2520. [DOI: 10.6028/NBS.IR.82-2520](https://doi.org/10.6028/NBS.IR.82-2520)
[^cleary2000]: Cleary, Thomas G. and Chernovsky, Amy and Grosshandler, William L. and Anderson, Melissa (2000). *Particulate Entry Lag in Spot-Type Smoke Detectors*. Fire Safety Science — Proceedings of the Sixth International Symposium, pp. 779–790. [DOI: 10.3801/IAFSS.FSS.6-779](https://doi.org/10.3801/IAFSS.FSS.6-779)
[^jin1978]: Jin, Tadahisa (1978). *Visibility Through Fire Smoke*. Journal of Fire & Flammability, Vol. 9, pp. 135–157.
[^purser2016]: Purser, David A. and McAllister, Jamie L. (2016). *Assessment of Hazards to Occupants from Smoke, Toxic Gases, and Heat*. SFPE Handbook of Fire Protection Engineering, pp. 2308–2428. [DOI: 10.1007/978-1-4939-2565-0_63](https://doi.org/10.1007/978-1-4939-2565-0_63)
[^mcgrattan2024fds]: McGrattan, Kevin and Hostikka, Simo and Floyd, Jason and McDermott, Randall and Vanella, Marcos (2024). *Fire Dynamics Simulator Technical Reference Guide (Volume 3: Validation)*. National Institute of Standards and Technology (NIST). [DOI: 10.6028/NIST.SP.1018-3](https://doi.org/10.6028/NIST.SP.1018-3)

<!-- END:BIB_FOOTNOTES -->
