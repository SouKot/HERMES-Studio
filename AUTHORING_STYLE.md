# HERMES Documentation Authoring Style Guide

All documentation under `ABM/docs_portal/docs/` is built with **Zensical** (`zensical.toml`), **MathJax 3 (`tags: "ams"`)**, **Pygments**, and `references.bib`.

## 1. Mathematical Equations & Citations
- Use inline LaTeX only for multi-term expressions inside text (`$L = \lambda W$`) and standard `\begin{equation} ... \label{eq:...} \end{equation}` for display equations that should be numbered.
- Reference numbered equations on the same page wrapped in inline math delimiters (`$\eqref{eq:...}$`) so `pymdownx.arithmatex` emits `.arithmatex` spans for MathJax 3. Never write bare `\eqref{...}` outside `$...$` and never manually hardcode equation numbers `(1)`, `(2)`.
- Use **SI units** consistently (`m`, `s`, `m/s`, `m²`, `kW`, `K`).
- Cite academic papers and standards using BibTeX keys from `references.bib` as standard Markdown footnotes (`[^kleinrock1975]`, `[^weidmann1993]`). After adding a citation key, run:
  ```bash
  python3 scripts/resolve_citations.py --sync
  ```
  Do not hand-edit anything inside `<!-- BEGIN:BIB_FOOTNOTES --> ... <!-- END:BIB_FOOTNOTES -->`.

## 2. Code Blocks, Tabs & Annotations
- Always tag Julia blocks with ```` ```julia ```` (never untagged ```` ``` ````) so Pygments highlighting and copy buttons work cleanly.
- Use PyMdown **inline code annotations** (`# (1)` + matching `1.` numbered explanation below the code block) when explaining `HermesAPI` hooks or critical configuration lines.
- Use `=== "Tab Title"` (`pymdownx.tabbed`) to compare Studio GUI clicks, `HermesAPI` code, and `.scenespec` JSON cleanly.

## 3. Maturity Disclosures & Cross-Linking
- Any page or section touching `SimFluid` / 3D Fire CFD MUST include an explicit `!!! warning "Experimental Preview"` admonition linking to `verification/index.md`.
- Do **not** duplicate low-level Julia package docstrings from open-core [`SimCore.jl`](https://github.com/SouKot/SimCore.jl) or [`SimDES.jl`](https://github.com/SouKot/SimDES.jl). Summarize concepts, state Studio workflows, and link outward to the upstream Documenter.jl pages.
- Never mention private filesystem paths, internal signing keys, or private enterprise modules (e.g., proprietary external solver connectors). `scripts/lint_docs.py` rejects leaks automatically.
