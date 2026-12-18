# Mathematical Formulations

This reference documents the governing equations solved by **HERMES Studio** across its discrete-event, material-handling, pedestrian crowd, and *Experimental Preview* fire/smoke engines. For low-level Julia package docstrings, refer to the open-core [`SimCore.jl`](https://github.com/SouKot/SimCore.jl) and [`SimDES.jl`](https://github.com/SouKot/SimDES.jl) repositories.

---

## 1. Discrete-Event Queueing & Conservative PDES (`SimDES.jl`)

*New to Kendall queueing notation ($M/M/1$, $M/M/c$), PASTA integrals, or conservative PDES lookahead? Start with the [DES & Queueing Quick-Guide](des-verification.md#des-primer).*

### 1.1 PASTA Time-Weighted Statistics & Little's Law

In `SimCore.SimStats` and `SimDES.jl`, state occupancy and utilization are integrated directly over continuous inter-event intervals $\Delta t_k = t_{k+1} - t_k$ rather than point snapshots so Poisson Arrivals See Time Averages (PASTA) holds strictly[^law2015]:

\begin{equation}
\bar{L} = \frac{1}{T} \int_0^T L(t)\,dt = \frac{1}{T} \sum_k L(t_k)\,\Delta t_k, \qquad \rho_{\text{eff}} = \frac{1}{c\,T} \int_0^T B(t)\,dt \label{eq:pasta-integral}
\end{equation}

where $T$ is the post-warmup observation horizon, $c$ is the station server count, and $B(t) \in [0, c]$ is the number of busy servers. Across any stable service station or network with effective throughput $\lambda_{\text{eff}}$, mean number in system $L$, mean queue size $L_q$, mean sojourn time $W$, and mean queue waiting time $W_q$, Little's Law[^kleinrock1975] holds independently of arrival or service distributions:

\begin{equation}
L = \lambda_{\text{eff}} W, \qquad L_q = \lambda_{\text{eff}} W_q, \qquad W = W_q + \mathbb{E}[S] \label{eq:littles-law}
\end{equation}

Both $\eqref{eq:pasta-integral}$ and $\eqref{eq:littles-law}$ are verified continuously in automated unit tests and exposed in Studio's [Verification Dossier Builder](../studio-guide/verification-dossier-builder.md).

### 1.2 Single-Server & Multi-Server Markovian Queues ($M/M/1$, $M/M/c$, $M/M/1/K$)

For an $M/M/1$ queue with Poisson arrivals at rate $\lambda$, exponential service at rate $\mu$, and utilization $\rho = \lambda / \mu < 1$[^kleinrock1975]:

\begin{equation}
L = \frac{\rho}{1 - \rho}, \qquad W_q = \frac{\rho}{\mu(1 - \rho)}, \qquad W = \frac{1}{\mu(1 - \rho)} \label{eq:mm1-wq}
\end{equation}

For an $M/M/c$ multi-server station with $c$ parallel identical servers, offered load $a = \lambda / \mu$, and per-server utilization $\rho = a / c < 1$, the probability that an arriving entity must wait is given by the **Erlang-C** formula $\eqref{eq:mmc-erlangc}$, yielding mean queue wait $\eqref{eq:mmc-wq}$[^kleinrock1975]:

\begin{equation}
C(c, a) = \frac{\dfrac{a^c}{c!\,(1 - \rho)}}{\sum_{k=0}^{c-1} \dfrac{a^k}{k!} + \dfrac{a^c}{c!\,(1 - \rho)}} \label{eq:mmc-erlangc}
\end{equation}

\begin{equation}
W_q = \frac{C(c, a)}{c\mu - \lambda}, \qquad L_q = \frac{\rho\,C(c, a)}{1 - \rho} \label{eq:mmc-wq}
\end{equation}

For a finite-capacity single-server system $M/M/1/K$ (total system limit $K$, blocking arrivals when $n = K$), the stationary blocking probability $\pi_K$ satisfies[^kleinrock1975]:

\begin{equation}
\pi_K = \begin{cases} \dfrac{(1 - \rho)\rho^K}{1 - \rho^{K+1}}, & \rho \ne 1, \\[8pt] \dfrac{1}{K + 1}, & \rho = 1. \end{cases} \label{eq:mm1k-blocking}
\end{equation}

### 1.3 General Service Time ($M/G/1$ & $M/D/1$)

When service times are i.i.d. with mean $\mathbb{E}[S] = 1/\mu$, second moment $\mathbb{E}[S^2]$, and squared coefficient of variation $c_s^2 = \operatorname{Var}(S)/(\mathbb{E}[S])^2$, steady-state mean wait obeys the **Pollaczek–Khinchine** formula $\eqref{eq:pk-mg1}$[^kleinrock1975]:

\begin{equation}
W_q = \frac{\lambda\,\mathbb{E}[S^2]}{2(1 - \rho)} = \frac{\rho}{1 - \rho}\left(\frac{1 + c_s^2}{2}\right)\mathbb{E}[S] \label{eq:pk-mg1}
\end{equation}

Setting deterministic service ($c_s^2 = 0$, $S = d = 1/\mu$) recovers the $M/D/1$ waiting time $\eqref{eq:md1-wq}$—exactly half that of $M/M/1$ ($c_s^2 = 1$) at matched $\rho$ and $\mu$:

\begin{equation}
W_q^{(M/D/1)} = \frac{\rho\,d}{2(1 - \rho)} \label{eq:md1-wq}
\end{equation}

### 1.4 Open Jackson Networks, Priorities, Failures, NHPP & Fork–Join

- **Open Jackson Networks:** Across $M$ Markovian stations with external Poisson arrivals $\gamma_i$ and routing matrix $P_{ji}$, effective arrival rates $\lambda_i$ satisfy the linear traffic equations $\eqref{eq:jackson-traffic}$[^jackson1957]:

\begin{equation}
\lambda_i = \gamma_i + \sum_{j=1}^{M} \lambda_j P_{ji}, \qquad \pi(n_1,\dots,n_M) = \prod_{i=1}^{M} (1 - \rho_i)\rho_i^{n_i} \quad (\rho_i = \lambda_i/\mu_i < 1) \label{eq:jackson-traffic}
\end{equation}

- **Non-Preemptive Head-of-Line Priority (`NP-HOL`):** For $P$ priority classes ($1$ highest) with arrival rates $\lambda_p$, class utilizations $\rho_p = \lambda_p \mathbb{E}[S_p]$, cumulative load $\sigma_p = \sum_{j=1}^p \rho_j < 1$, and mean residual service work $R = \frac{1}{2}\sum_{j=1}^P \lambda_j \mathbb{E}[S_j^2]$, Cobham's identity[^cobham1954] gives:

\begin{equation}
W_{q,p} = \frac{R}{(1 - \sigma_{p-1})(1 - \sigma_p)} \qquad (\sigma_0 = 0) \label{eq:cobham-priority}
\end{equation}

- **Markov Machine Availability:** A repairable server alternating between exponential up-time (rate $\alpha = 1/\text{MTBF}$) and repair time (rate $\beta = 1/\text{MTTR}$) has asymptotic steady-state availability $\eqref{eq:markov-availability}$:

\begin{equation}
A = \frac{\beta}{\alpha + \beta} = \frac{\text{MTBF}}{\text{MTBF} + \text{MTTR}} \label{eq:markov-availability}
\end{equation}

- **Non-Homogeneous Poisson Process (NHPP) Thinning:** Time-varying arrivals with intensity $\lambda(t) \le \lambda_{\max}$ on $[0, T]$ are sampled without discretization bias by generating homogeneous proposals at rate $\lambda_{\max}$ and accepting each proposal at time $t$ with probability $\eqref{eq:nhpp-thinning}$[^lewis1979]:

\begin{equation}
p_{\text{accept}}(t) = \frac{\lambda(t)}{\lambda_{\max}}, \qquad \mathbb{E}[N(T)] = \int_0^T \lambda(t)\,dt \label{eq:nhpp-thinning}
\end{equation}

- **Fork–Join Synchronization Bounds:** For jobs splitting simultaneously across $k$ parallel sub-stations with service durations $S_1, \dots, S_k$, expected synchronized join time satisfies the Baccelli–Makowski stochastic lower bound[^baccelli1989]:

\begin{equation}
\mathbb{E}[W_{\text{FJ}}] \ge \mathbb{E}\!\left[\max_{1 \le i \le k} W_i\right] \ge \max_{1 \le i \le k} \mathbb{E}[S_i] \label{eq:fork-join-bound}
\end{equation}

### 1.5 Conservative PDES Total Order & Safe Horizon (`ConservativePDESEngine`)

To keep parallel execution bit-for-bit deterministic with serial execution, `SimDES.jl` quantizes timestamps onto integer picoseconds ($t_{\text{ps}} \in \mathbb{Z}_{\ge 0}$) and orders every event lexicographically by the 4-tuple key `(t_ps, priority_eps, source_zone, seq)` alongside per-zone `Xoshiro` PRNG streams. Under Chandy–Misra–Bryant conservative PDES[^chandy1979], if each incoming directed wire $j \to k$ into `SubModelPartition` $k$ has configured physical transport delay (lookahead) $\Delta_{j \to k}^{\text{ps}} \ge 1\,\mathrm{ps}$ (`set_wire_delay!`), partition $k$ may advance independently up to its **Lower Bound on Time Stamp (LBTS) safe horizon** $H_k$ $\eqref{eq:pdes-lbts}$:

\begin{equation}
H_k = \min_{j \in \mathcal{I}(k)} \left( \text{promise}_{j \to k}^{\text{ps}} \right) - 1\,\mathrm{ps}, \qquad \text{promise}_{j \to k}^{\text{ps}} = t_{j}^{\text{next, ps}} + \Delta_{j \to k}^{\text{ps}} \label{eq:pdes-lbts}
\end{equation}

Because no incoming dependency can generate an event at $k$ with timestamp $\le H_k$, zero rollbacks or causal violations can occur, guaranteeing exact `EventKey` and IEEE-754 accumulator parity against `SerialDESEngine` across arbitrary thread counts.

---

## 2. Zero-Pressure Accumulation (`ZPA`) & Conveyor Kinematics

Unlike pure logical queues, physical conveyors in `SimDES.jl` enforce 1D spatial coordinates $x_i(t) \in [0, L]$ for belt length $L$, nominal speed $v_0 > 0$, product pitch $p_i > 0$, and inter-item safety gap $g \ge 0$:

\begin{equation}
T_0 = \frac{L}{v_0} \label{eq:conveyor-transit}
\end{equation}

Adjacent items $i$ (leading) and $i+1$ (trailing) must obey the non-collision physical headway inequality $\eqref{eq:conveyor-headway}$ at all simulation timestamps:

\begin{equation}
x_i(t) - x_{i+1}(t) \ge p_i + g \label{eq:conveyor-headway}
\end{equation}

Under `:accumulating` (ZPA) mode, when a downstream station blocks item $i$ at $x_1(t) = L$, trailing items arrest smoothly at their headway positions $x_{m}(t) = L - \sum_{k=1}^{m-1} (p_k + g)$ without exceeding physical accumulation capacity $\eqref{eq:conveyor-zpa-capacity}$:

\begin{equation}
N_{\max}(L, p, g) = \left\lfloor \frac{L + g}{p + g} \right\rfloor \label{eq:conveyor-zpa-capacity}
\end{equation}

When downstream clearance resumes or the belt unpauses after interval $\Delta t_{\text{pause}}$, kinematic arrival predictions shift cleanly forward by $\Delta t_{\text{pause}}$, preserving total entity conservation ($N_{\text{in\_system}} = N_{\text{arrivals}} - N_{\text{departures}}$).

---

## 3. Pedestrian Crowd Dynamics (`SimCrowd`)

In `SimCrowd`, pedestrian motion is organized into the three-level hierarchy defined by Hoogendoorn & Bovy[^hoogendoorn2004] (**Macroscopic** itinerary/exits $\to$ **Mesoscopic** pathfinding fields in Section 3.3 $\to$ **Microscopic** local collision avoidance in Section 3.2, calibrated against Section 3.1). For an intuitive explanation of how these layers fit together, see the [Pedestrian Simulation Primer](crowd-verification.md#crowd-primer).

### 3.1 Weidmann Empirical Fundamental Diagram

In unidirectional flow without panic crushing, desired pedestrian speed $v(\rho)$ degrades smoothly with local density $\rho$ ($\mathrm{ped/m^2}$) according to Weidmann's exponential fundamental diagram[^weidmann1993]:

\begin{equation}
v(\rho) = v_0 \left( 1 - \exp\left[ -\gamma \left( \frac{1}{\rho} - \frac{1}{\rho_{\max}} \right) \right] \right) \label{eq:weidmann-fd}
\end{equation}

with canonical free-flow walking speed $v_0 \approx 1.34\,\mathrm{m/s}$, shape parameter $\gamma = 1.913\,\mathrm{ped/m^2}$, and jam density $\rho_{\max} = 5.4\,\mathrm{ped/m^2}$. Calibrated Tier-1 micro solvers in `SimCrowd` are validated directly against $\eqref{eq:weidmann-fd}$.

### 3.2 Tier-1 Microscopic Steering & Force Solvers

`SimCrowd` certifies four complementary microscopic laws covering concourses, normal evacuation, bottlenecks, and high-density crush regimes:

1. **Calibrated Collision-Free Speed Model (`:csm_v3`):** Adapted from Tordeux, Chraibi & Seyfried[^tordeux2016] with rotational steering and XPBD overlap projection, agent speed depends exponentially on minimum directional spacing $s_i = \min_{j \in \mathcal{F}_i} (\|\mathbf{x}_j - \mathbf{x}_i\| - r_i - r_j)$ over neighbors $\mathcal{F}_i$ in front of unit heading $\mathbf{e}_i(\theta_i)$:

\begin{equation}
v_i^{\text{CSM}} = v_i^0 \left( 1 - \exp\left[ -\frac{\max(0, s_i - d_0)}{v_i^0 T} \right] \right), \qquad \mathbf{v}_i = v_i^{\text{CSM}} \left( \mathbf{e}_i + \sum_j R_{ij} \right) \label{eq:csm-v3}
\end{equation}

where $v_i^0$ is free-flow desired speed, $d_0$ is minimum interpersonal buffer distance, $T$ is the reaction/time-headway constant (`0.75 s`), and $R_{ij}$ is the lateral repulsion vector steering around neighbor $j$.

2. **Universal Time-to-Collision Power Law (`:ttc`):** Following Karamouzas, Skinner & Guy[^karamouzas2014], pairs with finite positive linear time-to-collision $\tau_{ij} > 0$ interact via a damped inverse-square anticipation energy potential $\eqref{eq:ttc-potential}$ whose negative spatial gradient steers proactively well before physical contact:

\begin{equation}
E(\tau_{ij}) = \frac{k}{\tau_{ij}^{2}} \exp\!\left(-\frac{\tau_{ij}}{\tau_0}\right), \qquad \mathbf{F}_{ij}^{\text{TTC}} = -\nabla_{\mathbf{x}_i} E(\tau_{ij}) \label{eq:ttc-potential}
\end{equation}

where $k$ sets avoidance force stiffness and $\tau_0$ (`3.0 s`) exponentially cuts off distant non-imminent interactions.

3. **Generalized Centrifugal Force Model (`:gcf`):** Incorporating relative approach velocity $v_{ij} = \max(0, (\mathbf{v}_i - \mathbf{v}_j)\cdot \mathbf{e}_{ij})$ alongside net edge-to-edge separation $d_{ij}$ along unit direction $\mathbf{e}_{ij}$, the GCF interaction force[^chraibi2010] scales dynamically with closing speed:

\begin{equation}
\mathbf{F}_{ij}^{\text{GCF}} = -m_i\,\frac{(\eta v_i^0 + v_{ij})^2}{d_{ij}}\,\mathbf{e}_{ij} \label{eq:gcf-force}
\end{equation}

where $m_i$ is agent mass and $\eta$ scales baseline stationary repulsion relative to desired walking speed $v_i^0$.

4. **Viscous Social Force Model (`:sfm_viscous`):** For high-density bottleneck arching and "faster-is-slower" crush dynamics ($\rho > 4.5\,\mathrm{ped/m^2}$)[^helbing2000], agent acceleration sums goal relaxation over time $\tau_{\text{relax}}$, socio-psychological exponential repulsion, and elastic-viscous physical contact forces without artificial position projection:

\begin{equation}
m_i \frac{d\mathbf{v}_i}{dt} = m_i \frac{v_i^0 \mathbf{e}_i^0 - \mathbf{v}_i}{\tau_{\text{relax}}} + \sum_{j \ne i} \left( A e^{(r_{ij}-d_{ij})/B}\mathbf{n}_{ij} + k_{\text{body}} g(r_{ij}-d_{ij})\mathbf{n}_{ij} + \mu_{\text{visc}} g(r_{ij}-d_{ij})\Delta v_{ji}^{t}\mathbf{t}_{ij} \right) \label{eq:sfm-viscous}
\end{equation}

where $r_{ij} = r_i + r_j$ is summed radii, $d_{ij} = \|\mathbf{x}_i - \mathbf{x}_j\|$ is center separation, $\mathbf{n}_{ij}$ and $\mathbf{t}_{ij}$ are normal and tangential unit vectors, $g(x) = \max(0, x)$ activates physical contact only on body overlap, $A, B$ govern social repulsion amplitude and decay length, $k_{\text{body}}$ is normal body-compression spring stiffness, $\mu_{\text{visc}}$ is viscous sliding damping, and $\Delta v_{ji}^t = (\mathbf{v}_j - \mathbf{v}_i)\cdot\mathbf{t}_{ij}$ is tangential slip velocity.

### 3.3 Tier-1 Mesoscopic Navigation (`FMM` & `MLECM`)

- **Dynamic Eikonal Fast Marching (`:fmm`):** Grid-based potential fields compute geodesic shortest-time arrival surfaces $T(\mathbf{x})$ over congestion-modulated speed fields $F(\mathbf{x}) > 0$ via the upwind Eikonal equation[^sethian1999], executed across CPU or a `16×16` shared-memory GPU tile-swept kernel:

\begin{equation}
\|\nabla T(\mathbf{x})\| = \frac{1}{F(\mathbf{x})}, \qquad T(\mathbf{x}_{\text{exit}}) = 0 \label{eq:eikonal-fmm}
\end{equation}

- **Multi-Layer Continuum / LCT+IRM (`:mlecm`):** Large concourse corridors track macroscopic density transport $\eqref{eq:mlecm-continuity}$ coupled with exact arbitrary-radius `MultiLayerLCT` clearance meshes and precomputed `IRM` route tables:

\begin{equation}
\frac{\partial \rho}{\partial t} + \nabla \cdot \bigl(\rho\,v(\rho)\,\hat{\mathbf{d}}(\mathbf{x}, t)\bigr) = 0 \label{eq:mlecm-continuity}
\end{equation}

### 3.4 Fruin Level of Service & ISO 20414 Statistical Convergence

Crowding comfort is classified using Fruin's Level of Service thresholds[^fruin1971] (`A`: $<0.31$, `B`: $0.31\text{–}0.43$, `C`: $0.43\text{–}0.72$, `D`: $0.72\text{–}1.08$, `E`: $1.08\text{–}2.17$, `F`: $>2.17\,\mathrm{ped/m^2}$). Under ISO 20414[^iso20414], total evacuation time ($\text{TET}$) across $n \ge 10$ independent seeded replications is reported with its two-sided Student-$t$ 95% confidence interval $\eqref{eq:student-t-ci}$:

\begin{equation}
\mathrm{CI}_{95\%}(\mathrm{TET}) = \overline{T}_{\text{evac}} \pm t_{0.975,\,n-1}\frac{s_T}{\sqrt{n}} \label{eq:student-t-ci}
\end{equation}

---

## 4. 3D Fire & Smoke CFD (`SimFluid` — Experimental Preview)

*New to Low-Mach fire modeling, LES turbulence, or smoke tenability? See the [Fire-CFD Terminology Quick-Guide](experimental-fire-scope.md#fire-cfd-primer).*

!!! warning "Experimental Preview — Read Before Using for Fire Engineering"
    `SimFluid` is shipped in HERMES Studio strictly as an **Experimental Preview**. While it implements Low-Mach buoyancy-driven smoke transport, Deardorff LES turbulence, `ConstantGrayRadiation`, Cleary detector lag, and Purser FED hazard coupling, several NIST FDS 6.11.1[^mcgrattan2024fds] physics terms remain under active development for `v0.5+`. See [Experimental Fire Scope](experimental-fire-scope.md).

### 4.1 Low-Mach Buoyant Flow & Thermodynamic Divergence

Following the standard Low-Mach fire dynamics decomposition $p(\mathbf{x}, t) = p_0(t) + \tilde{p}(\mathbf{x}, t)$ — filtering acoustic sound waves while retaining large thermal density gradients $(\rho - \rho_0)$ and hydrodynamic pressure head $H = \tilde{p}/\rho_0 + \frac{1}{2}\|\mathbf{u}\|^2$[^mcgrattan2024fds] — mass, momentum, and velocity-divergence constraints take the form:

\begin{equation}
\frac{\partial \rho}{\partial t} + \nabla \cdot (\rho \mathbf{u}) = 0 \label{eq:low-mach-mass}
\end{equation}

\begin{equation}
\frac{\partial \mathbf{u}}{\partial t} - \mathbf{u} \times \boldsymbol{\omega} + \nabla H = \frac{1}{\rho}\left[ (\rho - \rho_0)\mathbf{g} + \nabla \cdot \boldsymbol{\tau}_{\text{eff}} \right] \label{eq:low-mach-momentum}
\end{equation}

\begin{equation}
\nabla \cdot \mathbf{u} = \frac{\gamma - 1}{\gamma p_0}\left( \dot{q}''' + \dot{q}_r''' + \nabla \cdot (k \nabla T) \right) - \frac{1}{\gamma p_0}\frac{dp_0}{dt} \label{eq:low-mach-div}
\end{equation}

where $\mathbf{u}$ is gas velocity, $\boldsymbol{\omega} = \nabla \times \mathbf{u}$ is vorticity, $\mathbf{g}$ is gravity, $\boldsymbol{\tau}_{\text{eff}}$ is combined molecular + subgrid viscous stress, $\gamma$ is specific heat ratio, $\dot{q}'''$ and $\dot{q}_r'''$ are volumetric combustion and radiative heat source terms, and $k$ is thermal conductivity. Subgrid-scale turbulent momentum transport uses the Deardorff Large Eddy Simulation (LES) closure[^mcgrattan2024fds] with $C_v = 0.1$, turbulent Prandtl/Schmidt numbers $\mathrm{Pr}_t = \mathrm{Sc}_t = 0.5$, filter width $\Delta$, and subgrid kinetic energy $k_{\text{sgs}}$:

\begin{equation}
\nu_t = C_v\,\Delta\,\sqrt{k_{\text{sgs}}}, \qquad \Delta = (\Delta x\,\Delta y\,\Delta z)^{1/3} \label{eq:deardorff-les}
\end{equation}

### 4.2 Detector Activation & Occupant Tenability Coupling (`SimFluid` $\to$ `SimCrowd`)

- **Cleary Two-Parameter Spot Smoke Detector:** Sensing-chamber soot mass fraction $Y_{s,c}$ lags external plume soot $Y_{s,\text{ext}}$ through convective entry dwell time $\delta t_d = \alpha_e \|\mathbf{u}\|^{\beta_e}$ and chamber mixing time constant $\tau_m = \alpha_c \|\mathbf{u}\|^{\beta_c}$[^cleary2000]:

\begin{equation}
\frac{d Y_{s,c}}{dt} = \frac{Y_{s,\text{ext}}(t - \delta t_d) - Y_{s,c}(t)}{\tau_m} \label{eq:cleary-lag}
\end{equation}

- **Jin Optical Visibility & Fractional Effective Dose (FED):** Local optical extinction coefficient $K = K_m \rho Y_s$ (using specific extinction $K_m$, $\mathrm{m^2/kg}$) along an evacuee's eye-height voxel governs walking visibility $V$ (m)[^jin1978] and cumulative toxic/thermal hazard dose[^purser2016] ($\mathrm{FED} = 1.0$ denotes median incapacitation):

\begin{equation}
V = \frac{C_{\text{sign}}}{K} \qquad (C_{\text{sign}} \approx 3\text{ reflecting},\ 8\text{ illuminated}) \label{eq:jin-visibility}
\end{equation}

\begin{equation}
\mathrm{FED}(t) = \int_0^t \left[ \frac{\dot{D}_{\text{CO}}(s) + \dot{D}_{\text{HCN}}(s)}{100} \cdot \mathrm{HV}_{\mathrm{CO}_2}(s) + \dot{D}_{\text{heat}}(s) \right] ds \label{eq:purser-fed}
\end{equation}

where $\dot{D}_{\text{CO}}, \dot{D}_{\text{HCN}}, \dot{D}_{\text{heat}}$ are instantaneous incapacitation dose rates and $\mathrm{HV}_{\mathrm{CO}_2} \ge 1$ models $\mathrm{CO}_2$-driven hyperventilation uptake. Together, $\eqref{eq:pasta-integral}$–$\eqref{eq:purser-fed}$ establish the mathematical basis audited in [DES Verification](des-verification.md), [Crowd Verification](crowd-verification.md), and [Experimental Fire Scope](experimental-fire-scope.md).

<!-- BEGIN:BIB_FOOTNOTES -->

## References

[^law2015]: Law, Averill M. (2015). *Simulation Modeling and Analysis*. McGraw-Hill Education.
[^kleinrock1975]: Kleinrock, Leonard (1975). *Queueing Systems, Volume I: Theory*. Wiley-Interscience. [https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101](https://www.wiley.com/en-us/Queueing+Systems%2C+Volume+1%3A+Theory-p-9780471491101)
[^jackson1957]: Jackson, James R. (1957). *Networks of Waiting Lines*. Operations Research, Vol. 5(4), pp. 518–521. [DOI: 10.1287/opre.5.4.518](https://doi.org/10.1287/opre.5.4.518)
[^cobham1954]: Cobham, Alan (1954). *Priority Assignment in Waiting Line Problems*. Journal of the Operations Research Society of America, Vol. 2(1), pp. 70–76. [DOI: 10.1287/opre.2.1.70](https://doi.org/10.1287/opre.2.1.70)
[^lewis1979]: Lewis, Peter A. W. and Shedler, Gerald S. (1979). *Simulation of Nonhomogeneous Poisson Processes by Thinning*. Naval Research Logistics Quarterly, Vol. 26(3), pp. 403–413. [DOI: 10.1002/nav.3800260304](https://doi.org/10.1002/nav.3800260304)
[^baccelli1989]: Baccelli, François and Makowski, Armand M. and Shwartz, Adam (1989). *The Fork-Join Queue and Related Systems with Synchronization Constraints: Stochastic Ordering and Computable Bounds*. Advances in Applied Probability, Vol. 21(3), pp. 629–660. [DOI: 10.2307/1427640](https://doi.org/10.2307/1427640)
[^chandy1979]: Chandy, K. Mani and Misra, Jayadev (1979). *Distributed Simulation: A Case Study in Design and Verification of Distributed Programs*. IEEE Transactions on Software Engineering, Vol. SE-5(5), pp. 440–452. [DOI: 10.1109/TSE.1979.230182](https://doi.org/10.1109/TSE.1979.230182)
[^hoogendoorn2004]: Hoogendoorn, Serge P. and Bovy, Piet H. L. (2004). *Pedestrian Route-Choice and Activity Scheduling Theory and Models*. Transportation Research Part B: Methodological, Vol. 38(2), pp. 169–190. [DOI: 10.1016/S0191-2615(03)00007-9](https://doi.org/10.1016/S0191-2615(03)00007-9)
[^weidmann1993]: Weidmann, Ulrich (1993). *Transporttechnik der Fussgänger: Transporttechnische Eigenschaften des Fussgängerverkehrs (Literaturauswertung)*. ETH Zürich, Vol. 90. [DOI: 10.3929/ethz-a-000687810](https://doi.org/10.3929/ethz-a-000687810)
[^tordeux2016]: Tordeux, Antoine and Chraibi, Mohcine and Seyfried, Armin (2016). *Collision-Free Speed Model for Pedestrian Dynamics*. Traffic and Granular Flow '15, pp. 225–232. [DOI: 10.1007/978-3-319-33482-0_29](https://doi.org/10.1007/978-3-319-33482-0_29)
[^karamouzas2014]: Karamouzas, Ioannis and Skinner, Brian and Guy, Stephen J. (2014). *Universal Power Law Governing Pedestrian Interactions*. Physical Review Letters, Vol. 113(23), pp. 238701. [DOI: 10.1103/PhysRevLett.113.238701](https://doi.org/10.1103/PhysRevLett.113.238701)
[^chraibi2010]: Chraibi, Mohcine and Seyfried, Armin and Schadschneider, Andreas (2010). *Generalized Centrifugal-Force Model for Pedestrian Dynamics*. Physical Review E, Vol. 82(4), pp. 046111. [DOI: 10.1103/PhysRevE.82.046111](https://doi.org/10.1103/PhysRevE.82.046111)
[^helbing2000]: Helbing, Dirk and Farkas, Illés and Vicsek, Tamás (2000). *Simulating Dynamical Features of Escape Panic*. Nature, Vol. 407(6803), pp. 487–490. [DOI: 10.1038/35035023](https://doi.org/10.1038/35035023)
[^sethian1999]: Sethian, James A. (1999). *Level Set Methods and Fast Marching Methods: Evolving Interfaces in Computational Geometry, Fluid Mechanics, Computer Vision, and Materials Science*. Cambridge University Press.
[^fruin1971]: Fruin, John J. (1971). *Pedestrian Planning and Design*. Metropolitan Association of Urban Designers and Environmental Planners.
[^iso20414]: International Organization for Standardization (2020). *ISO 20414:2020 Fire Safety Engineering — Verification and Validation Protocol for Building Fire Evacuation Models*. ISO. [https://www.iso.org/standard/67943.html](https://www.iso.org/standard/67943.html)
[^mcgrattan2024fds]: McGrattan, Kevin and Hostikka, Simo and Floyd, Jason and McDermott, Randall and Vanella, Marcos (2024). *Fire Dynamics Simulator Technical Reference Guide (Volume 3: Validation)*. National Institute of Standards and Technology (NIST). [DOI: 10.6028/NIST.SP.1018-3](https://doi.org/10.6028/NIST.SP.1018-3)
[^cleary2000]: Cleary, Thomas G. and Chernovsky, Amy and Grosshandler, William L. and Anderson, Melissa (2000). *Particulate Entry Lag in Spot-Type Smoke Detectors*. Fire Safety Science — Proceedings of the Sixth International Symposium, pp. 779–790. [DOI: 10.3801/IAFSS.FSS.6-779](https://doi.org/10.3801/IAFSS.FSS.6-779)
[^jin1978]: Jin, Tadahisa (1978). *Visibility Through Fire Smoke*. Journal of Fire & Flammability, Vol. 9, pp. 135–157.
[^purser2016]: Purser, David A. and McAllister, Jamie L. (2016). *Assessment of Hazards to Occupants from Smoke, Toxic Gases, and Heat*. SFPE Handbook of Fire Protection Engineering, pp. 2308–2428. [DOI: 10.1007/978-1-4939-2565-0_63](https://doi.org/10.1007/978-1-4939-2565-0_63)

<!-- END:BIB_FOOTNOTES -->
