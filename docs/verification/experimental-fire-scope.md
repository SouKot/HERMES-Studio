# Experimental Fire & Smoke Scope (`SimFluid`)

!!! warning "Experimental Preview — Not Certified for Production Fire-Safety Sign-Off"
    **`SimFluid` is currently distributed as an Experimental Preview.** While HERMES Studio can simulate 3D buoyancy-driven smoke transport, couple smoke visibility and Purser FED into `SimCrowd` evacuation routes, and fire Cleary smoke-detector alarms into `SimDES` conveyor/HVAC interlocks, **full physical equivalence with NIST Fire Dynamics Simulator (FDS 6.11.1)[^mcgrattan2024fds] and experimental compartment validation have not yet been completed.** Do not rely on `SimFluid` outputs for statutory life-safety compliance or code sign-off until the `v0.5+` open validation suite ships.

---

## 0. Fire-CFD Terminology Quick-Guide {#fire-cfd-primer}

Readers coming from mechanical or discrete-event simulation without prior computational fire-dynamics background can use the summary below alongside the NIST Fire Dynamics Simulator (FDS) Technical Reference Guide[^mcgrattan2024fds] and the *SFPE Handbook of Fire Protection Engineering*[^purser2016]:

| Term / Acronym | Plain-English Physical Meaning |
| :--- | :--- |
| **Low-Mach Navier–Stokes** | Form of fluid equations tailored for low-speed (`< Mach 0.3`) buoyancy-driven fires: filters out fast acoustic sound waves (allowing realistic `~0.01–0.1 s` steps) while preserving large temperature-induced density changes. |
| **Deardorff LES** | *Large Eddy Simulation*: resolves large heat/smoke plumes directly on the grid and models sub-grid turbulent mixing with an eddy viscosity $\nu_t$ proportional to grid cell size $\Delta$. |
| **HRR (`kW`)** | *Heat Release Rate*: total thermal power output of a fire burner driving plume buoyancy. |
| **`KRES`** | Boundary kinetic-energy pressure head term used at open compartment doorways/vents to prevent unphysical velocity oscillations at inflows and outflows. |
| **RTE / `RADCAL`** | *Radiative Transport Equation*: ray-marching heat transfer from hot smoke/flames; `RADCAL` computes wavelength-band absorption of $\mathrm{H_2O}$, $\mathrm{CO_2}$, and soot vs. single-band gray absorption. |
| **CFL & Von Neumann Criteria** | Explicit numerical time-step limits ensuring flow advection ($\Delta t < \Delta x / \|\mathbf{u}\|$) and thermal diffusion remain stable. |
| **Cleary / Jin / Purser FED** | Smoke-to-egress coupling chain: **Cleary**[^cleary2000] models ceiling smoke-detector delay, **Jin**[^jin1978] maps optical smoke density to reduced walking visibility/speed, and **Purser FED**[^purser2016] integrates cumulative toxic gas & heat exposure (`FED = 1.0` = incapacitation). |
| **Steckler / McCaffrey** | Classic experimental fire benchmarks: **Steckler**[^steckler1982] measures temperature and velocity profiles through a room doorway; **McCaffrey** measures centerline plume temperature and upward velocity decay above an open burner. |

---

## 1. What Is Implemented Today (Preview Capabilities)

The current `SimFluid` prototype targets **coupled prototyping, fire-drill scenario design, and detector-to-crowd/DES workflow demonstrations**:

- **Low-Mach Buoyant Navier–Stokes Solver:** Staggered-grid projection solver supporting uniform and buoyant plume configurations (`dp0/dt`, Boussinesq/variable-density momentum, FFT/CG masked Poisson pressure projection).
- **Deardorff LES Subgrid Closure:** Eddy viscosity $C_v = 0.1$ with $\mathrm{Pr}_t = \mathrm{Sc}_t = 0.5$ on uniform Cartesian meshes.
- **Radiative Heat Fraction & `ConstantGrayRadiation`:** Radiative source fraction ($\chi_r = 0.2$) and threshold clipping (`QR_CLIP = 1000 W/m^3`) tuned against FDS open-plume twin diagnostics.
- **Spot Smoke Detector & Interlock Triggers:** Cleary two-parameter particulate entry-lag model[^cleary2000] feeding live alarm states into HERMES's coupled coordinator (`on_detector_trip!`) to redirect `SimCrowd` egress paths and trigger `SimDES` fire-shutter/conveyor interlocks.
- **Occupant Hazard Coupling (`SimFluid` $\to$ `SimCrowd`):** Cell-level optical extinction $K$ mapped to Jin visibility[^jin1978] speed reduction and Purser Fractional Effective Dose (FED)[^purser2016] hazard tracking.

---

## 2. Occupant–Fluid Coupling: Default 1-Way vs. Opt-In Weak 2-Way {#weak-two-way-coupling}

HERMES distinguishes between **one-way hazard sampling** (`SimFluid → SimCrowd`), **weak thermodynamic two-way coupling** (`SimCrowd ↔ SimFluid` heat and $\text{CO}_2$ source terms), and **strong aerodynamic/geometric coupling** (physical doorway blockage and momentum drag). Only the first two exist in runtime today; the third is on the post-`v0.5` roadmap.

**How to read this table:** Each row compares one coupling tier (**Coupling Tier**) by its **Status in `v0.1.0-beta`**, what fields transfer **Fluid $\to$ Crowd**, what feedback transfers **Crowd $\to$ Fluid**, and **Recommended Use**.

| Coupling Tier | Status in `v0.1.0-beta` | Fluid $\to$ Crowd | Crowd $\to$ Fluid | Recommended Use |
| :--- | :--- | :--- | :--- | :--- |
| **1-Way Hazard Coupling** | **Default in HERMES Studio** (`enable_two_way = false`) | Jin/Fridolf smoke walking speed reduction + Purser FED (`CO`, $\text{CO}_2$ hyperventilation, $\text{O}_2$ hypoxia, convective heat) | None (fluid solver sees static empty geometry) | All NIST FDS / Steckler fire V&V baselines and fire-driven ASET/RSET evacuation studies |
| **Weak Thermodynamic 2-Way** | **Implemented (Opt-In)** (`enable_two_way = true`) | Same Jin/Fridolf + Purser FED sampling | Non-atomic sort-and-reduce scatter of sensible metabolic heat (`occupant_heat_watts`, default `120 W`) and exhaled $\text{CO}_2$ (`occupant_co2_gps`, default `0.008 g/s`) | Qualitative crowd-warmth or exploratory enclosed-room experiments where limitations below are acceptable |
| **Strong Aerodynamic & Geometric 2-Way** | **Not Implemented (Roadmap)** | — | Doorway orifice choking, body volume displacement ($\phi < 1$), bluff-body aerodynamic drag, wake mixing, exertion-scaled $\text{O}_2$ sink | Planned post-`v0.5` research (porous Brinkman penalization & unlumped $\text{CO}_2/\text{O}_2$ species) |

### How to Enable Weak Two-Way Coupling

You can opt into weak thermodynamic two-way coupling from any of the three authoring interfaces:

=== "HERMES Studio Inspector"
    1. Select your **`fluid_domain`** element on the 2D Canvas, 3D Viewport, or Outliner.
    2. Open **Scene Properties / Element Inspector** $\to$ **Process** tab $\to$ **Boundary & Crowd Coupling**.
    3. Toggle **Weak 2-Way Crowd Coupling** (`enable_two_way`) to **On**.
    4. Optionally adjust **Occupant Metabolic Heat** (`occupant_heat_watts`, default `120.0 W`) and **Occupant Exhaled CO2** (`occupant_co2_gps`, default `0.008 g/s`).

=== "SceneSpec JSON (`.scenespec.json`)"
    Inside the `"properties"` dictionary of your `"fluid_domain"` element, set `"enable_two_way": true`:

    ```json
    {
      "id": "fluid_compartment",
      "kind": "fluid_domain",
      "properties": {
        "enable_one_way": true,
        "enable_two_way": true,
        "occupant_heat_watts": 120.0,
        "occupant_co2_gps": 0.008
      }
    }
    ```

=== "Standalone Julia (`SimFluid` API)"
    Construct `CrowdCoupler` with explicit thermodynamic feedback parameters:

    ```julia
    coupler = CrowdCoupler(
        backend, max_agents;
        enable_one_way = true,
        enable_two_way = true,
        occupant_heat_watts = 120.0,
        occupant_co2_gps = 0.008,
    )
    ```

    Note the default difference: standalone `SimFluid.CrowdCoupler` defaults to `enable_two_way = true`, whereas HERMES Studio's SceneSpec compiler defaults `enable_two_way` to **`false`** so Studio fire scenarios remain directly comparable to empty-compartment V&V benchmarks.

### Pitfalls & Modeling Limitations (Read Before Enabling)

!!! caution "Understand These Four Pitfalls Before Interpreting Weak 2-Way Results"
    1. **Lumped `Y_prod` scaling under-reports respiratory $\text{CO}_2$ by $\approx 6.6\times$:** `scatter_occupant_loads!` adds pure exhaled $\text{CO}_2$ mass directly into the lumped combustion-products mass fraction `Y_prod`. Because `co2_mole_fraction_from_products` multiplies `Y_prod` by `y_co2_in_prod = 0.1514` (the stoichiometric methane combustion product fraction), non-fire indoor-air-quality (IAQ) $\text{CO}_2$ concentration readouts under-report human respiratory $\text{CO}_2$ by roughly $1 / 0.1514 \approx 6.6\times$ and conflate it with combustion products until an unlumped `Y_co2` transport scalar ships.
    2. **No $\text{O}_2$ inhalation sink and no exhaled $\text{CO}$:** Agents *sample* local `Y_co`, `Y_prod`, `X_O2`, and $T$ to integrate Purser FED without removing inhaled gas mass ($\text{O}_2$, $\text{CO}$, soot) from Eulerian cells (only negligible implicit air-fraction dilution occurs as `Y_prod` rises). Humans do not exhale $\text{CO}$, and `Y_co` is untouched by occupant scattering.
    3. **No doorway blockage, volume displacement, or smoke-layer wake mixing:** Moving or jamming evacuees do not reduce doorway cross-sectional area (no orifice choking or neutral-plane shift), do not displace gas volume ($\phi = 1$), and do not exert aerodynamic drag on stratified smoke layers. A jammed exit doorway will not starve a compartment fire of make-up air.
    4. **Fixed metabolic rates & V&V baseline drift:** `occupant_heat_watts` and `occupant_co2_gps` are static per-agent constants (not scaled dynamically with locomotion speed or panic exertion). Enabling `enable_two_way = true` introduces heat and product sources absent in unoccupied experimental baselines (Steckler NBSIR 82-2520[^steckler1982], open-plume FDS twins), so **always leave it `false` for fire-solver verification**—and remember that during active `50–5000 kW` fires, $120\text{ W}$ and $0.008\text{ g/s}$ per agent are physically negligible compared to the fire source.

---

## 3. Diagnostic Progress & Open Physical Gaps vs. NIST FDS 6.11.1

Internal side-by-side twin-case diagnostics (matched `14×19×11` methane burner open-plume domain, dry air at `293.15 K`, `NOISE=.FALSE.`, $\chi_r = 0.2$) established both what already aligns and what must still be engineered before stabilization:

### Verified Alignment & Fixes Already Landed

- **Heat Release Rate (HRR) & Radiative Fraction Parity:** Burner snapping, `tanh` ramp ($\tau = 1\,\mathrm{s}$), and `QR_CLIP` match FDS HRR within **`~2%`** during flame ramp-up (`4.02` vs `3.98 kW` at `0.2 s`; `25.11` vs `24.63 kW` at `0.7 s`).
- **KRES Initialization Impulse Resolved:** Eliminated a spurious constraint-correction open-boundary impulse during initial velocity projection, keeping uniform-flow initialization error below `1e-12 m/s`.
- **Single-Endpoint RTE Factor Relaxation:** Fixed per-step radiation correction relaxation to update cleanly once per committed timestep endpoint instead of three times per substep.

### Remaining Known Gaps Before Production Fire Certification

**How to read this table:** Each row isolates one fire-physics sub-model (`Sub-Model / Feature`), showing what production NIST FDS 6.11.1 does (**NIST FDS 6.11.1 Reference Behavior**), what `SimFluid`'s preview currently supports or omits (**Current `SimFluid` Preview Gap**), and which release milestone targets closure (**Target Milestone**).

| Sub-Model / Feature | NIST FDS 6.11.1 Reference Behavior | Current `SimFluid` Preview Gap | Target Milestone |
| :--- | :--- | :--- | :--- |
| **Dynamic Open-Boundary Pressure (`KRES`)** | Stable outflow/inflow switch (`H = p_ext/ρ + KRES`) on long runs | `KRES`-off runs complete cleanly; `KRES`-on open-top twin still exhibits a `~2.25 s` lateral downflow stall under investigation | `v0.5` |
| **Thermodynamic Divergence** | Includes full species & enthalpy diffusion plus flux-limited enthalpy advection | Uses heat release, radiation, conduction, and $dp_0/dt$ with fixed $\gamma = 1.4$ (omits species enthalpy diffusion) | `v0.5` |
| **Coupled Wall Conduction** | Multi-layer solid thermal conduction feeding convective/radiative flux back to gas | Preview staged path uses one-way/inert wall boundaries; full coupled multi-material wall feedback with radiation in progress | `v0.5` |
| **Multi-Band Radiation (`RADCAL`)** | Finite-volume angular sweep with spectral gas absorption (`H2O`, `CO2`, soot) | `ConstantGrayRadiation` uses gray absorption coefficients (`104`-angle ray marcher prototype) | `v0.5+` |
| **Combustion & Extinction** | General mixing-time / finite-rate reaction + flame extinction model | Analytic single-step methane path (`Y_fuel`, `Y_prod`, `Y_soot`, `Y_co`); no extinction criterion yet | `v0.5+` |
| **Time-Step Control & `.fds` Import** | Coupled CFL + Von Neumann (`1.1x / 0.9x`) controller & native `.fds` parser | CFL-only clamp; `.fds` geometry/reaction importer not yet exposed publicly | `v0.5+` |
| **GPU-Resident Pressure Poisson** | — | Staged FFT currently falls back through host memory; native GPU FFT residency planned after physics parity | `v0.6` |

---

## 4. Graduation Criteria (`Experimental Preview` $\to$ `V&V Mature`)

Before `SimFluid` is promoted from *Experimental Preview* to a production-certified fire model, HERMES will publish an **open, reproducible NIST FDS comparison repository** meeting all of the following acceptance gates:

1. **Steckler Compartment Doorway Flows[^steckler1982]:** Full duration (`> 120 s` steady-state) upper/lower-layer gas temperature profiles and neutral-plane height matching experimental thermocouple/velocity rakes within published NIST uncertainty bands.
2. **McCaffrey Buoyant Plume Correlations:** Centerline plume temperature rise and upward velocity decay across continuous, intermittent, and far-field regimes.
3. **Closed Wall-Conductive Compartment Fires:** Coupled multi-material wall thermal feedback validated against NIST FDS 6.11.1[^mcgrattan2024fds] with both `KRES` open boundaries and radiation active.
4. **Full Reproducible Benchmark Harness:** Open `.scenespec.json` + `.fds` twin scripts runnable on user hardware without private test assets.

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^mcgrattan2024fds]: McGrattan, Kevin and Hostikka, Simo and Floyd, Jason and McDermott, Randall and Vanella, Marcos (2024). *Fire Dynamics Simulator Technical Reference Guide (Volume 3: Validation)*. National Institute of Standards and Technology (NIST). [DOI: 10.6028/NIST.SP.1018-3](https://doi.org/10.6028/NIST.SP.1018-3)
[^purser2016]: Purser, David A. and McAllister, Jamie L. (2016). *Assessment of Hazards to Occupants from Smoke, Toxic Gases, and Heat*. SFPE Handbook of Fire Protection Engineering, pp. 2308–2428. [DOI: 10.1007/978-1-4939-2565-0_63](https://doi.org/10.1007/978-1-4939-2565-0_63)
[^cleary2000]: Cleary, Thomas G. and Chernovsky, Amy and Grosshandler, William L. and Anderson, Melissa (2000). *Particulate Entry Lag in Spot-Type Smoke Detectors*. Fire Safety Science — Proceedings of the Sixth International Symposium, pp. 779–790. [DOI: 10.3801/IAFSS.FSS.6-779](https://doi.org/10.3801/IAFSS.FSS.6-779)
[^jin1978]: Jin, Tadahisa (1978). *Visibility Through Fire Smoke*. Journal of Fire & Flammability, Vol. 9, pp. 135–157.
[^steckler1982]: Steckler, Kenneth D. and Quintiere, James G. and Rinkinen, William J. (1982). *Flow Induced by Fire in a Compartment*. National Bureau of Standards (NIST), NBSIR 82-2520. [DOI: 10.6028/NBS.IR.82-2520](https://doi.org/10.6028/NBS.IR.82-2520)

<!-- END:BIB_FOOTNOTES -->
