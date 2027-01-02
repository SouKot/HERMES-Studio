# HERMES Reproducible Benchmark Suite (`SimDES.jl` & Peer Comparisons)

Standalone benchmark scripts comparing open-core [`SimDES.jl`](https://github.com/SouKot/SimDES.jl) and `SimCrowd` benchmarks against established Julia and Python libraries (`ConcurrentSim.jl`, `DiscreteEvents.jl`, `SimPy`, `Agents.jl`, and `JuPedSim`).

## Scenarios Included

1. **$M/M/1$ Single-Server Queue (`bench_mm1_simdes.jl`, `bench_mm1_simpy.py`, `peers/bench_mm1_agents_eventqueue.jl`, `peers/bench_mm1_concurrentsim.jl`, `peers/bench_mm1_discreteevents.jl`)**
   - $\lambda = 0.8\,\mathrm{s}^{-1}$, $\mu = 1.0\,\mathrm{s}^{-1}$ ($\rho = 0.80$), analytical $W_q = 4.0\,\mathrm{s}$.
2. **4-Stage Tandem Conveyor Sortation Network (`bench_tandem_conveyor_simdes.jl`, `bench_tandem_conveyor_simpy.py`)**
   - Demonstrates `SimDES.jl` Serial & multi-core PDES scaling vs. `SimPy` on a 4-station belt pipeline.
3. **64-Zone / 16-SubModel Multi-Core PDES Scaling (`bench_pdes_scaling_simdes.jl`, `peers/bench_pdes_64zone_agents.jl`, `peers/bench_pdes_64zone_concurrentsim.jl`)**
   - `8` parallel 8-stage sortation lines (`64` zones across `16` SubModels, `5.0 s` physical transfer belts, `3.82M` events), demonstrating `1T -> 8T` monotonic PDES speedup with bit-for-bit determinism.
4. **Crowd Corridor, V&V Accuracy & Scaling (`crowd_peers/bench_crowd_jupedsim.py`, `crowd_peers/bench_vv_accuracy_jupedsim.py`, `crowd_peers/bench_crowd_agentsjl.jl`)**
   - Open corridor scaling (`1k -> 50k` at $\rho = 0.5\,\mathrm{ped/m^2}$, $\Delta t = 0.05\,\mathrm{s}$) + side-by-side RiMEA `T1/T4/T6/T12`, Weidmann FD, Seyfried, and IMO-4/IMO-8 accuracy checks across `JuPedSim 1.4.2` (`CSM-V1`, `CSM-V3`, `GCFM`, `SFM`).

## Quick Start

```bash
# 1. Core SimDES.jl vs. SimPy (~15s quick / ~60s full)
python3 -m pip install -r requirements.txt
julia --project=. -e 'using Pkg; Pkg.instantiate()'
bash run_all.sh --quick
bash run_all.sh --full

# 2. 64-Zone PDES Scaling (8 threads)
julia --project=. -t 8 bench_pdes_scaling_simdes.jl --t-end 1500 --repeats 3

# 3. Peer Julia & Crowd Comparisons (isolated env)
julia --project=/tmp/peer_env -e 'using Pkg; Pkg.add(["ConcurrentSim","ResumableFunctions","DiscreteEvents","Agents","Distributions","JSON"])'
julia --project=/tmp/peer_env peers/bench_mm1_agents_eventqueue.jl
julia --project=/tmp/peer_env peers/bench_pdes_64zone_agents.jl
julia --project=/tmp/peer_env peers/bench_mm1_concurrentsim.jl
julia --project=/tmp/peer_env peers/bench_mm1_discreteevents.jl
julia --project=/tmp/peer_env peers/bench_pdes_64zone_concurrentsim.jl
julia --project=/tmp/peer_env crowd_peers/bench_crowd_agentsjl.jl
python3 crowd_peers/bench_crowd_jupedsim.py        # requires pip install jupedsim shapely numpy
python3 crowd_peers/bench_vv_accuracy_jupedsim.py  # RiMEA/Weidmann/Seyfried/IMO-8 V&V accuracy comparison
```

Generated reports are written under `results/` (gitignored).
