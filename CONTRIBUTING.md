# Contributing to HERMES Studio

Thank you for helping test and improve **HERMES Studio**!

Note that compiled HERMES Studio desktop binaries are distributed from a private application repository, while documentation, examples, benchmarks, and the core open-source Julia solver packages accept community contributions directly.

## Ways to Contribute Here (`SouKot/HERMES-Studio`)

1. **Bug Reports & Install Diagnostics** — Use the [Bug Report template](https://github.com/SouKot/HERMES-Studio/issues/new/choose). Paste the output of `./hermes --verify-only` and (if inside Studio) **Copy Debug Info for GitHub Issue**.
2. **Documentation Improvements** — Edit Markdown pages under `docs/` and run:
   ```bash
   python3 -m pip install -r requirements.txt
   python3 scripts/resolve_citations.py --check
   python3 scripts/lint_docs.py --scan-portal docs
   zensical build --clean --strict
   ```
3. **Example Models (`examples/`)** — Share clean, self-contained `.scenespec.json` models in [Show & Tell Discussions](https://github.com/SouKot/HERMES-Studio/discussions) or open a PR adding them under `examples/` with a short README description.
4. **Reproducible Benchmarks (`benchmarks/`)** — Propose fairer, cleaner, or additional peer comparisons with full OS/CPU/GPU specs disclosed.
5. **Verification Questions** — Open a Verification Question issue referencing the exact equation/benchmark and expected vs. observed output.

## Contributing Julia Solver Code

For bug fixes, new queueing/conveyor features, tests, or performance improvements in the open-core Julia packages, open PRs directly at:

- [`SouKot/SimCore.jl`](https://github.com/SouKot/SimCore.jl) (AGPLv3)
- [`SouKot/SimDES.jl`](https://github.com/SouKot/SimDES.jl) (AGPLv3)

All contributions to `docs/`, `examples/`, and `benchmarks/` in this repository are submitted under the **MIT License** (see [`LICENSE`](LICENSE)).
