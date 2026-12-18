#!/usr/bin/env python3
"""Reproducible 4-stage tandem conveyor sortation network benchmark in SimPy."""

from __future__ import annotations

import argparse
import json
import random
import statistics
import sys
import time
from pathlib import Path

import simpy


def run_once(t_end: float, seed: int, belt_delay_s: float = 5.0) -> tuple[float, dict[str, float]]:
    lam = 80.0
    mu = 100.0
    rng = random.Random(seed)
    env = simpy.Environment()
    stages = [simpy.Resource(env, capacity=1) for _ in range(4)]

    total_arrivals = 0
    total_departures = 0
    stage_events = 0
    sojourn_sum = 0.0
    stage_sojourn_sum = 0.0

    def entity_flow(entry_t: float):
        nonlocal total_departures, stage_events, sojourn_sum, stage_sojourn_sum
        t_stage_acc = 0.0
        for idx, srv in enumerate(stages):
            s_enter = env.now
            with srv.request() as req:
                yield req
                yield env.timeout(rng.expovariate(mu))
                t_stage_acc += env.now - s_enter
                stage_events += 2  # stage arrival + departure equivalent
            if idx < 3:
                yield env.timeout(belt_delay_s)
        total_departures += 1
        sojourn_sum += env.now - entry_t
        stage_sojourn_sum += t_stage_acc

    def arrival_generator():
        nonlocal total_arrivals
        while True:
            yield env.timeout(rng.expovariate(lam))
            total_arrivals += 1
            env.process(entity_flow(env.now))

    t0 = time.perf_counter()
    env.process(arrival_generator())
    env.run(until=t_end)
    elapsed_s = time.perf_counter() - t0

    w_total = sojourn_sum / max(total_departures, 1)
    w_stages = stage_sojourn_sum / max(total_departures, 1)
    return elapsed_s, {
        "total_arrivals": float(total_arrivals),
        "total_departures": float(total_departures),
        "total_events": float(stage_events),
        "w_total": w_total,
        "w_stages": w_stages,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Benchmark 4-stage tandem conveyor in SimPy.")
    parser.add_argument("--t-end", type=float, default=250.0)
    parser.add_argument("--seed", type=int, default=77777)
    parser.add_argument("--repeats", type=int, default=3)
    parser.add_argument("--json-out", type=Path, default=None)
    args = parser.parse_args()

    theo_w_total = 4.0 * 0.05 + 3.0 * 5.0  # 15.20 s
    _ = run_once(50.0, args.seed)

    times: list[float] = []
    last_stats: dict[str, float] = {}
    for _ in range(args.repeats):
        elapsed_s, stats = run_once(args.t_end, args.seed)
        times.append(elapsed_s)
        last_stats = stats

    median_s = statistics.median(times)
    total_events = int(last_stats["total_events"])
    events_per_s = total_events / median_s
    w_err_pct = abs(last_stats["w_total"] - theo_w_total) / theo_w_total * 100.0
    if w_err_pct >= 5.0:
        raise RuntimeError(
            f"SimPy Tandem W_total validation failed: {last_stats['w_total']:.4f} vs {theo_w_total:.2f}"
        )

    print(
        f"SimPy Tandem       | t_end={args.t_end:.0f} | events={total_events} | "
        f"median={median_s:.4f}s | {events_per_s / 1e6:.3f}M events/s | "
        f"W_total={last_stats['w_total']:.4f}s (theo {theo_w_total:.2f}s)"
    )

    if args.json_out is not None:
        args.json_out.parent.mkdir(parents=True, exist_ok=True)
        payload = {
            "engine": f"SimPy ({simpy.__version__})",
            "python_version": sys.version.split()[0],
            "simpy_version": simpy.__version__,
            "t_end": args.t_end,
            "repeats": args.repeats,
            "median_wall_s": round(median_s, 6),
            "min_wall_s": round(min(times), 6),
            "total_arrivals": int(last_stats["total_arrivals"]),
            "total_departures": int(last_stats["total_departures"]),
            "total_events": total_events,
            "events_per_s": round(events_per_s, 2),
            "w_total": round(last_stats["w_total"], 6),
            "w_stages": round(last_stats["w_stages"], 6),
            "w_theory": round(theo_w_total, 6),
            "w_rel_err_pct": round(w_err_pct, 4),
        }
        args.json_out.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
