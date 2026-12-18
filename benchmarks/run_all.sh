#!/usr/bin/env bash
set -euo pipefail

BENCH_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESULTS_DIR="${HERMES_BENCH_RESULTS_DIR:-${BENCH_DIR}/results}"
mkdir -p "${RESULTS_DIR}"

MODE="${1:---quick}"
case "${MODE}" in
  --quick)
    MM1_T_END=125000
    TANDEM_T_END=250
    REPEATS=3
    ;;
  --full)
    MM1_T_END=1250000
    TANDEM_T_END=2500
    REPEATS=3
    ;;
  *)
    echo "Usage: bash run_all.sh [--quick | --full]" >&2
    exit 2
    ;;
esac

if [[ -n "${HERMES_BENCH_PYTHON:-}" && -x "${HERMES_BENCH_PYTHON}" ]]; then
  PYTHON_BIN="${HERMES_BENCH_PYTHON}"
elif [[ -x "/tmp/hermes_bench_venv/bin/python3" ]]; then
  PYTHON_BIN="/tmp/hermes_bench_venv/bin/python3"
elif [[ -x "/tmp/hermes_docs_venv/bin/python3" ]] && /tmp/hermes_docs_venv/bin/python3 -c "import simpy" >/dev/null 2>&1; then
  PYTHON_BIN="/tmp/hermes_docs_venv/bin/python3"
else
  PYTHON_BIN="$(command -v python3)"
fi

if [[ -n "${HERMES_JULIA_BIN:-}" && -x "${HERMES_JULIA_BIN}" ]]; then
  JULIA_BIN="${HERMES_JULIA_BIN}"
elif command -v julia >/dev/null 2>&1; then
  JULIA_BIN="$(command -v julia)"
elif [[ -x "${HOME}/.juliaup/bin/julia" ]]; then
  JULIA_BIN="${HOME}/.juliaup/bin/julia"
else
  echo "ERROR: julia binary not found. Set HERMES_JULIA_BIN." >&2
  exit 1
fi

JULIA_PROJ="${HERMES_SIMDES_PROJECT:-${BENCH_DIR}}"
THREADS="${HERMES_BENCH_THREADS:-4}"

echo "==> Benchmark mode: ${MODE} (M/M/1 t_end=${MM1_T_END}, Tandem t_end=${TANDEM_T_END}, repeats=${REPEATS})"
echo "==> Python: ${PYTHON_BIN}"
echo "==> Julia:  ${JULIA_BIN} --project=${JULIA_PROJ} -t ${THREADS}"

"${PYTHON_BIN}" "${BENCH_DIR}/bench_mm1_simpy.py" \
  --t-end "${MM1_T_END}" --repeats "${REPEATS}" \
  --json-out "${RESULTS_DIR}/mm1_simpy.json"

"${JULIA_BIN}" --project="${JULIA_PROJ}" "${BENCH_DIR}/bench_mm1_simdes.jl" \
  --t-end "${MM1_T_END}" --repeats "${REPEATS}" \
  --json-out "${RESULTS_DIR}/mm1_simdes.json"

"${PYTHON_BIN}" "${BENCH_DIR}/bench_tandem_conveyor_simpy.py" \
  --t-end "${TANDEM_T_END}" --repeats "${REPEATS}" \
  --json-out "${RESULTS_DIR}/tandem_simpy.json"

"${JULIA_BIN}" --project="${JULIA_PROJ}" -t "${THREADS}" "${BENCH_DIR}/bench_tandem_conveyor_simdes.jl" \
  --t-end "${TANDEM_T_END}" --repeats "${REPEATS}" --mode all \
  --json-out "${RESULTS_DIR}/tandem_simdes.json"

"${PYTHON_BIN}" - <<'PY' "${RESULTS_DIR}" "${MODE}"
import json
import platform
import subprocess
import sys
from pathlib import Path

res_dir = Path(sys.argv[1])
mode = sys.argv[2]

mm1_py = json.loads((res_dir / "mm1_simpy.json").read_text())
mm1_jl = json.loads((res_dir / "mm1_simdes.json").read_text())
td_py = json.loads((res_dir / "tandem_simpy.json").read_text())
td_jl = json.loads((res_dir / "tandem_simdes.json").read_text())

cpu_model = platform.processor() or "Unknown"
try:
    for line in Path("/proc/cpuinfo").read_text().splitlines():
        if line.startswith("model name"):
            cpu_model = line.split(":", 1)[1].strip()
            break
except OSError:
    pass

summary = {
    "mode": mode,
    "os": f"{platform.system()} {platform.release()} ({platform.machine()})",
    "cpu_model": cpu_model,
    "python_version": mm1_py["python_version"],
    "simpy_version": mm1_py["simpy_version"],
    "julia_version": mm1_jl["julia_version"],
    "mm1": {
        "simpy": mm1_py,
        "simdes": mm1_jl,
        "speedup_simdes_vs_simpy": round(mm1_py["median_wall_s"] / mm1_jl["median_wall_s"], 2),
    },
    "tandem": {
        "simpy": td_py,
        "simdes": td_jl,
    },
}
(res_dir / "summary.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")

md = [
    "# Measured Benchmark Summary",
    "",
    f"- **Mode:** `{mode}`",
    f"- **OS:** `{summary['os']}`",
    f"- **CPU:** `{summary['cpu_model']}`",
    f"- **Julia:** `v{summary['julia_version']}` (`{td_jl['julia_threads']}` threads for PDES)",
    f"- **Python / SimPy:** `Python {summary['python_version']}` / `SimPy {summary['simpy_version']}`",
    "",
    "## M/M/1 Queue (lambda=0.8, mu=1.0, rho=0.8, analytical Wq=4.0s)",
    "",
    "| Engine | Events | Median Wall (s) | Throughput | Speedup vs SimPy | Wq (s) | Rel Err |",
    "|---|---:|---:|---:|---:|---:|---:|",
    f"| {mm1_py['engine']} | {mm1_py['total_events']:,} | {mm1_py['median_wall_s']:.4f} | {mm1_py['events_per_s']/1e6:.3f}M/s | 1.0x | {mm1_py['wq_sim']:.4f} | {mm1_py['wq_rel_err_pct']:.2f}% |",
    f"| {mm1_jl['engine']} | {mm1_jl['total_events']:,} | {mm1_jl['median_wall_s']:.4f} | {mm1_jl['events_per_s']/1e6:.2f}M/s | **{summary['mm1']['speedup_simdes_vs_simpy']:.1f}x** | {mm1_jl['wq_sim']:.4f} | {mm1_jl['wq_rel_err_pct']:.2f}% |",
    "",
    "## 4-Stage Tandem Conveyor Network (5.0s belt delays, analytical W_total=15.20s)",
    "",
    "| Engine | Events | Median Wall (s) | Throughput | Speedup vs SimPy | W_total (s) | Parity |",
    "|---|---:|---:|---:|---:|---:|---|",
    f"| {td_py['engine']} | {td_py['total_events']:,} | {td_py['median_wall_s']:.4f} | {td_py['events_per_s']/1e6:.3f}M/s | 1.0x | {td_py['w_total']:.4f} | Reference |",
]
for r in td_jl["runs"]:
    sp = td_py["median_wall_s"] / r["median_wall_s"]
    parity = "BIT-EXACT" if r["bit_exact_serial_parity"] else "DIFF"
    md.append(
        f"| {r['label']} | {r['total_events']:,} | {r['median_wall_s']:.4f} | {r['events_per_s']/1e6:.2f}M/s | **{sp:.1f}x** | {r['w_total']:.4f} | {parity} |"
    )

(res_dir / "summary.md").write_text("\n".join(md) + "\n", encoding="utf-8")
print("==> Wrote summary to:", res_dir / "summary.md")
PY
