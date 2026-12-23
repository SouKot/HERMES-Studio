# Built-In Conveyor Labs (`Examples -> Conveyor Lab`)

HERMES Studio ships with **10 verified Conveyor Lab micro-models** accessible directly under **Examples -> Conveyor Lab** inside the desktop app. Each model isolates one mechanical conveyor law so you can verify accumulation, gap limits, merges, diverters, and backpressure visually in seconds.

## Governing Discharge Law

For zero-pressure accumulating (`accumulating`) conveyors running at belt speed $v$ ($\mathrm{m/s}$) with product length pitch $p$ ($\mathrm{m}$) and minimum sensor gap $g$ ($\mathrm{m}$), steady discharge throughput $R_{\max}$ obeys $\eqref{eq:cl-rate}$:

\begin{equation}
R_{\max} = \frac{v}{p + g} \label{eq:cl-rate}
\end{equation}

Increasing minimum gap $g$ lowers maximum throughput immediately, whereas a continuous belt (`free_flow`) halts the entire belt whenever its lead product blocks.

---

## Index of All 10 Conveyor Labs

| # | Lab Title | Conveyor Mode | Key Behavior & What to Observe |
| :---: | :--- | :--- | :--- |
| **1** | **Free-flow stop-and-go** | `free_flow` | `10 m` belt at `1 m/s` feeding a `4 s` machine. Entire belt freezes together the instant the lead item blocks, holding spacing fixed with `0` overlaps (`0.25/s` throughput). |
| **2** | **Gap sets throughput** | `accumulating` vs. `free_flow` | Four fed belts at `1 m/s`, `0.5 m` pitch with gaps `0`, `0.5`, and `1.5 m`. Verify $\eqref{eq:cl-rate}$ gives `2.0`, `1.0`, and `0.5/s` while `free_flow` stays at `2.0/s`. |
| **3** | **Accumulation packing** | `accumulating` | Three `8 m` belts ahead of a stopped sink. Trailing items pack behind the stalled leader one slot (`pitch + gap`) apart (`0.5`, `0.75`, and `1.5 m`), never dropping off the belt. |
| **4** | **Mode comparison** | All 3 modes | Side-by-side comparison of `free_flow`, `accumulating`, and `indexing` ahead of an identical `4 s` machine (`0.25/s` throughput, different WIP packing and hold behavior). |
| **5** | **Diverter to open paths** | `free_flow` + routing | Belt feeding slow machine A (`8 s`) and fast machine B (`2 s`) under probabilistic `50/50`, round-robin, and shortest-queue rules. Blocking prevents item loss when A is busy. |
| **6** | **Chain backpressure** | Series chain | `free_flow -> accumulating -> indexing` ahead of a `10 s` station. Observe jam propagation backward from Belt 3 to Belt 2 to Belt 1 to Source with strict slot clamping. |
| **7** | **Machine breakdown** | `free_flow` + MTBF | Random breakdowns (`MTBF = 40 s`, `MTTR = 15 s`). Belt halts cleanly while the downstream server repairs, then resumes with zero items lost. |
| **8** | **Blocking after service** | `accumulating` | Fast `0.5 s` press feeding a 3-slot belt into a slow `4 s` machine. When the belt fills, finished parts hold inside the press (`BLOCKED`) rather than spilling. |
| **9** | **Merge at the inlet** | `free_flow` | Two `1/s` sources merging onto a belt capped at `1.25/s` (`0.8 m` pitch at `1 m/s`). Sources wait cleanly without inlet violation or overlapping items. |
| **10** | **Indexing steps and hold** | `indexing` | `1.5 s` indexing bed pulses advancing items by whole slots (`0.5 + 0.5 = 1.0 m`). Free outlet yields `0.667/s`; blocked outlet freezes every pulse across the bed. |

Try modifying a lab's `Conveyor Mode` or `Minimum Gap` mid-experiment to watch real-time state pills (`[ EMPTY ]`, `[ BLOCKED ]`) respond live on the 2D canvas.
