#!/usr/bin/env python3
"""
bench_crowd_jupedsim.py — Head-to-head throughput benchmark of JuPedSim (C++ core + Python API).

Measures BOTH CollisionFreeSpeedModel (V1) and CollisionFreeSpeedModelV3 (rotational steering)
at ρ = 0.5 ped/m², dt = 0.05 s for N ∈ {1_000, 5_000, 10_000, 50_000}, matching SimCrowd Track 3.
"""

from __future__ import annotations

import argparse
import json
import math
import statistics
import sys
import time
from pathlib import Path

import jupedsim as jps
import numpy as np
import shapely


def build_corridor_geo(side_len: float):
    return shapely.box(0.0, 0.0, side_len + 6.0, side_len)


def place_open_crowd(n: int, rho: float = 0.5, seed: int = 42) -> tuple[float, list[tuple[float, float]]]:
    side_len = math.sqrt(n / rho)
    cols = math.ceil(math.sqrt(n))
    rows = math.ceil(n / cols)
    dx = (side_len - 0.8) / max(1, cols - 1)
    dy = (side_len - 0.8) / max(1, rows - 1)
    rng = np.random.default_rng(seed)
    positions: list[tuple[float, float]] = []
    for k in range(n):
        ix = k % cols
        iy = k // cols
        px = min(side_len - 0.3, max(0.3, 0.4 + ix * dx + (rng.random() - 0.5) * 0.08))
        py = min(side_len - 0.3, max(0.3, 0.4 + iy * dy + (rng.random() - 0.5) * 0.08))
        positions.append((float(px), float(py)))
    return side_len, positions


def bench_open_corridor(n: int, variant: str, repeats: int = 3, dt: float = 0.05) -> dict[str, float]:
    side_len, positions = place_open_crowd(n, rho=0.5, seed=42)
    geo = build_corridor_geo(side_len)
    n_steps = 10 if n <= 10_000 else 5

    step_medians: list[float] = []
    setup_times: list[float] = []

    for _ in range(repeats):
        t_setup0 = time.perf_counter()
        if variant == "csm_v1":
            model = jps.CollisionFreeSpeedModel(
                strength_neighbor_repulsion=10.0,
                range_neighbor_repulsion=0.15,
                strength_geometry_repulsion=5.0,
                range_geometry_repulsion=0.02,
            )
        else:
            model = jps.CollisionFreeSpeedModelV3()

        sim = jps.Simulation(model=model, geometry=geo, dt=dt)
        exit_poly = [
            (side_len + 4.5, 0.2),
            (side_len + 5.8, 0.2),
            (side_len + 5.8, side_len - 0.2),
            (side_len + 4.5, side_len - 0.2),
        ]
        exit_stage = sim.add_exit_stage(exit_poly)
        journey = sim.add_journey(jps.JourneyDescription([exit_stage]))
        for pos in positions:
            if variant == "csm_v1":
                params = jps.CollisionFreeSpeedModelAgentParameters(
                    time_gap=0.75,
                    desired_speed=1.34,
                    radius=0.18,
                    position=pos,
                    journey_id=journey,
                    stage_id=exit_stage,
                )
            else:
                params = jps.CollisionFreeSpeedModelV3AgentParameters(
                    position=pos,
                    time_gap=0.75,
                    desired_speed=1.34,
                    radius=0.18,
                    strength_neighbor_repulsion=10.0,
                    range_neighbor_repulsion=0.15,
                    strength_geometry_repulsion=5.0,
                    range_geometry_repulsion=0.02,
                    journey_id=journey,
                    stage_id=exit_stage,
                )
            sim.add_agent(params)
        setup_times.append(time.perf_counter() - t_setup0)

        for _ in range(2):
            sim.iterate()

        t0 = time.perf_counter()
        for _ in range(n_steps):
            sim.iterate()
        elapsed_ms = (time.perf_counter() - t0) * 1000.0
        step_medians.append(elapsed_ms / n_steps)

    med_ms = statistics.median(step_medians)
    rtf = (dt * 1000.0) / med_ms
    return {
        "variant": variant,
        "N": n,
        "median_step_ms": round(med_ms, 4),
        "min_step_ms": round(min(step_medians), 4),
        "rtf_dt_0_05s": round(rtf, 2),
        "setup_s": round(statistics.median(setup_times), 4),
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Benchmark JuPedSim CSM-V1 & CSM-V3 scaling.")
    parser.add_argument("--repeats", type=int, default=3)
    parser.add_argument("--json-out", type=Path, default=None)
    args = parser.parse_args()

    print(f"JuPedSim {jps.__version__} (Python {sys.version.split()[0]}) Open-Corridor Scaling (rho=0.5, dt=0.05s):")
    results = {}
    for variant in ("csm_v1", "csm_v3"):
        rows = []
        print(f"  -- {variant.upper()} --")
        for n in (1_000, 5_000, 10_000, 50_000):
            res = bench_open_corridor(n, variant=variant, repeats=args.repeats)
            rows.append(res)
            print(
                f"  N={n:6d} | step={res['median_step_ms']:8.3f} ms | "
                f"RTF={res['rtf_dt_0_05s']:6.2f}x | setup={res['setup_s']:.3f}s"
            )
        results[variant] = rows

    if args.json_out is not None:
        args.json_out.parent.mkdir(parents=True, exist_ok=True)
        payload = {
            "engine": f"JuPedSim ({jps.__version__})",
            "python_version": sys.version.split()[0],
            "jupedsim_version": jps.__version__,
            "scaling_rho_0_5": results,
        }
        args.json_out.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
