#!/usr/bin/env python3
"""Reproducible M/M/1 throughput & analytical accuracy benchmark for SimPy."""

from __future__ import annotations

import argparse
import json
import random
import statistics
import sys
import time
from pathlib import Path

import simpy


def run_once(lam: float, mu: float, t_end: float, seed: int) -> tuple[float, dict[str, float]]:
    rng = random.Random(seed)
    env = simpy.Environment()
    server = simpy.Resource(env, capacity=1)

    total_arrivals = 0
    total_departures = 0
    wait_time_sum = 0.0
    sojourn_time_sum = 0.0
    busy_time = 0.0

    def entity_flow(arrival_t: float):
        nonlocal total_departures, wait_time_sum, sojourn_time_sum, busy_time
        with server.request() as req:
            yield req
            wait_time_sum += env.now - arrival_t
            svc = rng.expovariate(mu)
            busy_time += svc
            yield env.timeout(svc)
            total_departures += 1
            sojourn_time_sum += env.now - arrival_t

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

    total_events = total_arrivals + total_departures
    wq_sim = wait_time_sum / max(total_departures, 1)
    util = busy_time / t_end
    return elapsed_s, {
        "total_arrivals": float(total_arrivals),
        "total_departures": float(total_departures),
        "total_events": float(total_events),
        "wq_sim": wq_sim,
        "utilization": util,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Benchmark M/M/1 queue in SimPy.")
    parser.add_argument("--t-end", type=float, default=125_000.0)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--repeats", type=int, default=3)
    parser.add_argument("--json-out", type=Path, default=None)
    args = parser.parse_args()

    lam = 0.8
    mu = 1.0
    theo_wq = (lam / mu) / (mu * (1.0 - lam / mu))

    # Small warmup iteration for symmetry
    _ = run_once(lam, mu, 1_000.0, args.seed)

    times: list[float] = []
    last_stats: dict[str, float] = {}
    for r in range(args.repeats):
        elapsed_s, stats = run_once(lam, mu, args.t_end, args.seed + r)
        times.append(elapsed_s)
        last_stats = stats

    median_s = statistics.median(times)
    total_events = int(last_stats["total_events"])
    events_per_s = total_events / median_s
    wq_rel_err = abs(last_stats["wq_sim"] - theo_wq) / theo_wq

    if wq_rel_err >= 0.05:
        raise RuntimeError(
            f"SimPy M/M/1 Wq validation failed: got {last_stats['wq_sim']:.4f}, "
            f"expected {theo_wq:.4f} (err={wq_rel_err * 100:.2f}%)"
        )

    print(
        f"SimPy M/M/1    | t_end={args.t_end:.0f} | events={total_events} | "
        f"median={median_s:.4f}s | {events_per_s / 1e6:.3f}M events/s | "
        f"Wq={last_stats['wq_sim']:.4f} (theo {theo_wq:.4f}, err={wq_rel_err * 100:.2f}%)"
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
            "wq_sim": round(last_stats["wq_sim"], 6),
            "wq_theory": round(theo_wq, 6),
            "wq_rel_err_pct": round(wq_rel_err * 100.0, 4),
            "utilization": round(last_stats["utilization"], 6),
        }
        args.json_out.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
