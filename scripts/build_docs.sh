#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORTAL_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

if [[ -n "${HERMES_DOCS_VENV:-}" && -x "${HERMES_DOCS_VENV}/bin/zensical" ]]; then
  ZENSICAL_BIN="${HERMES_DOCS_VENV}/bin/zensical"
elif [[ -x "${PORTAL_DIR}/.venv/bin/zensical" ]]; then
  ZENSICAL_BIN="${PORTAL_DIR}/.venv/bin/zensical"
elif [[ -x "/tmp/hermes_docs_venv/bin/zensical" ]]; then
  ZENSICAL_BIN="/tmp/hermes_docs_venv/bin/zensical"
elif command -v zensical >/dev/null 2>&1; then
  ZENSICAL_BIN="$(command -v zensical)"
else
  echo "ERROR: zensical CLI not found. Set HERMES_DOCS_VENV or install requirements.txt." >&2
  exit 1
fi

echo "==> Checking BibTeX citations..."
python3 "${PORTAL_DIR}/scripts/resolve_citations.py" --check --bib "${PORTAL_DIR}/references.bib" --docs "${PORTAL_DIR}/docs"

echo "==> Linting links, LaTeX math, and public hygiene..."
python3 "${PORTAL_DIR}/scripts/lint_docs.py" "${PORTAL_DIR}/docs"

echo "==> Building Zensical static site (strict + clean)..."
cd "${PORTAL_DIR}"
"${ZENSICAL_BIN}" build --clean --strict

echo "==> Docs build succeeded: ${PORTAL_DIR}/site"
