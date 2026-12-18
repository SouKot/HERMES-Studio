#!/usr/bin/env python3
"""
bench_vv_accuracy_jupedsim.py — Standardized empirical V&V accuracy comparison for JuPedSim 1.4.2.

Evaluates JuPedSim models (CSM-V1 default/calibrated, CSM-V3 default/calibrated, GCFM, SFM)
on the same core RiMEA / IMO / Weidmann / Seyfried / Zhang tests tracked by SimCrowd:
  - RiMEA T1 / IMO-1: 40 m x 2 m free-flow walking speed (29.85 s +/- 2.5%)
  - RiMEA T4 / Weidmann FD: mean corridor speed at rho ∈ {0.5, 1.0, 2.0, 3.0} ped/m²
  - RiMEA T6 / IMO-6: 20 agents rounding 90° L-corridor (100% completion, 0 exceptions)
  - RiMEA T12 / Seyfried (2009) + IMO-4: doorway width scaling b ∈ {0.8, 1.0, 1.2, 1.6, 2.0, 2.4} m
  - IMO Test 8: bidirectional corridor 0% -> 25% -> 50% opposing flow progression
"""

from __future__ import annotations

import argparse
import json
import math
import statistics
import sys
from pathlib import Path

import jupedsim as jps
import numpy as np
import shapely

WEIDMANN_REF = {
    0.5: 1.300,
    1.0: 1.064,
    2.0: 0.608,
    3.0: 0.332,
}


def make_model_and_agent(spec: str):
    if spec == "jps_csm_v1_default":
        m = jps.CollisionFreeSpeedModel()
        dt = 0.05
        def mk(journey, stage, pos, v0=1.34):
            return jps.CollisionFreeSpeedModelAgentParameters(
                position=pos, time_gap=1.0, desired_speed=v0, radius=0.18,
                journey_id=journey, stage_id=stage,
            )
        return m, mk, dt
    if spec == "jps_csm_v3_default":
        m = jps.CollisionFreeSpeedModelV3()
        dt = 0.05
        def mk(journey, stage, pos, v0=1.34):
            return jps.CollisionFreeSpeedModelV3AgentParameters(
                position=pos, time_gap=1.0, desired_speed=v0, radius=0.18,
                journey_id=journey, stage_id=stage,
            )
        return m, mk, dt
    if spec == "jps_csm_v3_calibrated":
        m = jps.CollisionFreeSpeedModelV3()
        dt = 0.05
        def mk(journey, stage, pos, v0=1.34):
            return jps.CollisionFreeSpeedModelV3AgentParameters(
                position=pos, time_gap=0.75, desired_speed=v0, radius=0.18,
                strength_neighbor_repulsion=10.0, range_neighbor_repulsion=0.15,
                journey_id=journey, stage_id=stage,
            )
        return m, mk, dt
    if spec == "jps_gcfm_default":
        m = jps.GeneralizedCentrifugalForceModel()
        dt = 0.01
        def mk(journey, stage, pos, v0=1.34):
            return jps.GeneralizedCentrifugalForceModelAgentParameters(
                position=pos, desired_speed=v0, journey_id=journey, stage_id=stage,
            )
        return m, mk, dt
    if spec == "jps_sfm_default":
        m = jps.SocialForceModel()
        dt = 0.01
        def mk(journey, stage, pos, v0=1.34):
            return jps.SocialForceModelAgentParameters(
                position=pos, desired_speed=v0, radius=0.22,
                journey_id=journey, stage_id=stage,
            )
        return m, mk, dt
    raise ValueError(spec)


def test_rimea_t1(spec: str) -> dict[str, float | bool]:
    model, mk, dt = make_model_and_agent(spec)
    geo = shapely.box(0.0, 0.0, 44.0, 2.0)
    sim = jps.Simulation(model=model, geometry=geo, dt=dt)
    ex = sim.add_exit_stage([(42.0, 0.2), (43.5, 0.2), (43.5, 1.8), (42.0, 1.8)])
    j = sim.add_journey(jps.JourneyDescription([ex]))
    sim.add_agent(mk(j, ex, (2.0, 1.0), 1.34))

    t = 0.0
    t_cross = None
    while t < 60.0 and sim.agent_count() > 0:
        ag = next(sim.agents())
        if ag.position[0] >= 42.0:
            t_cross = t
            break
        sim.iterate()
        t += dt
    if t_cross is None:
        t_cross = t
    # Walking 40 m from x=2.0 to x=42.0 -> reference 40 / 1.34 = 29.85 s
    err_pct = abs(t_cross - 29.85) / 29.85 * 100.0
    return {"t_40m_s": round(t_cross, 3), "err_pct": round(err_pct, 2), "pass": err_pct <= 2.5}


def test_weidmann_fd(spec: str) -> dict[str, object]:
    """Long 32 m x 3 m corridor with recycled periodic-like sample block for densities 0.5..3.0."""
    speeds = {}
    errors = []
    for rho in (0.5, 1.0, 2.0, 3.0):
        model, mk, dt = make_model_and_agent(spec)
        L, W = 32.0, 3.0
        geo = shapely.box(0.0, 0.0, L + 6.0, W)
        sim = jps.Simulation(model=model, geometry=geo, dt=dt)
        ex = sim.add_exit_stage([(L + 4.0, 0.1), (L + 5.5, 0.1), (L + 5.5, W - 0.1), (L + 4.0, W - 0.1)])
        j = sim.add_journey(jps.JourneyDescription([ex]))

        # Fill [1.0, 25.0] x [0.25, 2.75] (area = 24 * 2.5 = 60 m^2) or full width 24*3 = 72 m^2 at target rho
        area = 24.0 * 3.0
        n = int(round(rho * area))
        cols = max(1, int(math.ceil(math.sqrt(n * 24.0 / 3.0))))
        rows = int(math.ceil(n / cols))
        dx = 23.2 / max(1, cols - 1)
        dy = 2.4 / max(1, rows - 1)
        rng = np.random.default_rng(42)
        for k in range(n):
            r, c = divmod(k, cols)
            x = min(24.7, max(0.8, 0.9 + c * dx + (rng.random() - 0.5) * 0.04))
            y = min(2.75, max(0.25, 0.3 + r * dy + (rng.random() - 0.5) * 0.04))
            sim.add_agent(mk(j, ex, (float(x), float(y)), 1.34))

        # Warmup 2.0s then track displacement of interior agents in x ∈ [4, 22] over 4.0s
        n_warm = int(round(2.0 / dt))
        try:
            for _ in range(n_warm):
                sim.iterate()
            x0 = {ag.id: ag.position[0] for ag in sim.agents() if 4.0 <= ag.position[0] <= 20.0}
            t_meas = 4.0
            n_meas = int(round(t_meas / dt))
            for _ in range(n_meas):
                sim.iterate()
            v_samples = [
                (ag.position[0] - x0[ag.id]) / t_meas
                for ag in sim.agents()
                if ag.id in x0
            ]
            v_mean = statistics.mean(v_samples) if v_samples else 0.0
        except Exception:
            v_mean = float("nan")
        speeds[str(rho)] = round(v_mean, 4) if not math.isnan(v_mean) else None
        if not math.isnan(v_mean):
            errors.append(abs(v_mean - WEIDMANN_REF[rho]) / WEIDMANN_REF[rho] * 100.0)
        else:
            errors.append(float("nan"))

    valid_errs = [e for e in errors if not math.isnan(e)]
    max_err = max(valid_errs) if len(valid_errs) == 4 else float("nan")
    return {
        "speeds": speeds,
        "weidmann_max_err_pct": round(max_err, 2) if not math.isnan(max_err) else None,
        "pass_15pct": (not math.isnan(max_err) and max_err <= 15.0),
    }


def test_rimea_t6(spec: str) -> dict[str, object]:
    model, mk, dt = make_model_and_agent(spec)
    h_arm = shapely.box(0.0, 0.0, 12.0, 2.0)
    v_arm = shapely.box(10.0, 0.0, 12.0, 12.0)
    geo = shapely.union(h_arm, v_arm)
    sim = jps.Simulation(model=model, geometry=geo, dt=dt)
    ex = sim.add_exit_stage([(10.2, 10.5), (11.8, 10.5), (11.8, 11.8), (10.2, 11.8)])
    j = sim.add_journey(jps.JourneyDescription([ex]))

    rng = np.random.default_rng(7)
    for k in range(20):
        x = 0.5 + (k % 10) * 0.8 + (rng.random() - 0.5) * 0.1
        y = 0.5 + (k // 10) * 0.9 + (rng.random() - 0.5) * 0.1
        sim.add_agent(mk(j, ex, (float(x), float(y)), 1.34))

    t = 0.0
    exited = 0
    err = None
    try:
        while t < 60.0 and sim.agent_count() > 0:
            sim.iterate()
            t += dt
        exited = 20 - sim.agent_count()
    except Exception as exc:
        err = str(exc)
        exited = 20 - sim.agent_count()
    return {"passed": exited, "total": 20, "pct": round(exited / 20 * 100.0, 1), "error": err}


def run_door_width(spec: str, width: float) -> dict[str, float]:
    model, mk, dt = make_model_and_agent(spec)
    room_l, room_w = 10.0, 4.0
    cy = 2.0
    hw = width / 2.0
    room = shapely.box(0.0, 0.0, room_l, room_w)
    door = shapely.box(room_l - 0.01, cy - hw, room_l + 2.0, cy + hw)
    geo = shapely.union(room, door)
    sim = jps.Simulation(model=model, geometry=geo, dt=dt)
    ex = sim.add_exit_stage([(10.5, cy - hw + 0.02), (11.0, cy - hw + 0.02), (11.0, cy + hw - 0.02), (10.5, cy + hw - 0.02)])
    j = sim.add_journey(jps.JourneyDescription([ex]))

    n = 80
    rng = np.random.default_rng(42)
    cols = math.ceil(math.sqrt(n * 9.0 / 3.4))
    rows = math.ceil(n / cols)
    sp_x = 9.0 / (cols + 1)
    sp_y = 3.4 / (rows + 1)
    for k in range(n):
        r, c = divmod(k, cols)
        x = max(0.3, min(9.7, 0.5 + (c + 1) * sp_x + 0.05 * (rng.random() - 0.5)))
        y = max(0.3, min(3.7, 0.3 + (r + 1) * sp_y + 0.05 * (rng.random() - 0.5)))
        sim.add_agent(mk(j, ex, (float(x), float(y)), 1.34))

    t = 0.0
    n_passed = 0
    t_first = None
    t_last = None
    try:
        while t < 120.0 and sim.agent_count() > 0:
            sim.iterate()
            t += dt
            rem = n - sim.agent_count() - n_passed
            if rem > 0:
                if t_first is None:
                    t_first = t
                t_last = t
                n_passed += rem
    except Exception:
        pass
    flow = (n_passed - 1) / (t_last - t_first) if (n_passed > 1 and t_first and t_last and t_last > t_first) else 0.0
    return {"width_m": width, "flow_ped_per_s": round(flow, 4), "passed": n_passed}


def test_seyfried_and_imo4(spec: str) -> dict[str, object]:
    widths = [0.8, 1.0, 1.2, 1.6, 2.0, 2.4]
    runs = [run_door_width(spec, w) for w in widths]
    xs = np.array([r["width_m"] for r in runs], dtype=float)
    ys = np.array([r["flow_ped_per_s"] for r in runs], dtype=float)
    if np.all(ys > 0):
        slope, intercept = np.polyfit(xs, ys, 1)
        y_pred = slope * xs + intercept
        ss_res = float(np.sum((ys - y_pred) ** 2))
        ss_tot = float(np.sum((ys - np.mean(ys)) ** 2))
        r2 = 1.0 - ss_res / ss_tot if ss_tot > 0 else 0.0
    else:
        slope, r2 = float("nan"), float("nan")
    imo4 = next(r["flow_ped_per_s"] for r in runs if abs(r["width_m"] - 1.0) < 1e-6)
    return {
        "widths": runs,
        "seyfried_r2": round(r2, 4) if not math.isnan(r2) else None,
        "seyfried_slope": round(float(slope), 3) if not math.isnan(slope) else None,
        "imo4_1m_door_flow": imo4,
    }


def test_imo8_counterflow(spec: str) -> dict[str, object]:
    out = {}
    for pct in (0, 25, 50):
        model, mk, dt = make_model_and_agent(spec)
        L, W = 20.0, 3.6
        geo = shapely.box(0.0, 0.0, L, W)
        sim = jps.Simulation(model=model, geometry=geo, dt=dt)
        ex_right = sim.add_exit_stage([(18.8, 0.1), (19.8, 0.1), (19.8, W - 0.1), (18.8, W - 0.1)])
        ex_left = sim.add_exit_stage([(0.2, 0.1), (1.2, 0.1), (1.2, W - 0.1), (0.2, W - 0.1)])
        j_r = sim.add_journey(jps.JourneyDescription([ex_right]))
        j_l = sim.add_journey(jps.JourneyDescription([ex_left]))

        n_tot = 60
        n_opp = int(round(n_tot * pct / 100.0))
        n_fwd = n_tot - n_opp
        for k in range(n_fwd):
            x = 1.6 + (k % 10) * 0.55
            y = 0.45 + (k // 10) * 0.50
            sim.add_agent(mk(j_r, ex_right, (x, y), 1.34))
        for k in range(n_opp):
            x = 18.4 - (k % 10) * 0.55
            y = 0.45 + (k // 10) * 0.50
            sim.add_agent(mk(j_l, ex_left, (x, y), 1.34))

        t = 0.0
        try:
            while t < 90.0 and sim.agent_count() > 0:
                sim.iterate()
                t += dt
            rem = sim.agent_count()
        except Exception:
            rem = sim.agent_count()
        out[f"{pct}pct"] = {"tet_s": round(t, 2), "remaining": rem}
    return out


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--json-out", type=Path, default=None)
    args = parser.parse_args()

    specs = [
        "jps_csm_v1_default",
        "jps_csm_v3_default",
        "jps_csm_v3_calibrated",
        "jps_gcfm_default",
        "jps_sfm_default",
    ]
    report = {"jupedsim_version": jps.__version__, "python_version": sys.version.split()[0], "models": {}}

    for s in specs:
        print(f"=== Evaluating JuPedSim model: {s} ===")
        t1 = test_rimea_t1(s)
        t4 = test_weidmann_fd(s)
        t6 = test_rimea_t6(s)
        t12 = test_seyfried_and_imo4(s)
        imo8 = test_imo8_counterflow(s)
        print(
            f"  T1={t1['t_40m_s']}s (err {t1['err_pct']}%) | Weidmann max err={t4['weidmann_max_err_pct']}% {t4['speeds']} | "
            f"T6={t6['passed']}/20 | Seyfried R2={t12['seyfried_r2']} slope={t12['seyfried_slope']} IMO4={t12['imo4_1m_door_flow']} | "
            f"IMO8={imo8['0pct']['tet_s']}->{imo8['25pct']['tet_s']}->{imo8['50pct']['tet_s']} (rem {imo8['50pct']['remaining']})"
        )
        report["models"][s] = {
            "rimea_t1": t1,
            "weidmann_fd": t4,
            "rimea_t6": t6,
            "seyfried_t12_imo4": t12,
            "imo8_counterflow": imo8,
        }

    if args.json_out is not None:
        args.json_out.parent.mkdir(parents=True, exist_ok=True)
        args.json_out.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
