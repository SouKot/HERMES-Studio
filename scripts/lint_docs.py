#!/usr/bin/env python3
"""Verify internal links, heading anchors, LaTeX equations, and public leak hygiene."""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

FENCE_RE = re.compile(r"^\s*(```|~~~)")
HEADING_RE = re.compile(r"^(#{1,6})\s+(.+?)\s*$")
LINK_RE = re.compile(r"(?<!!)\[[^\]]*\]\(([^)]+)\)")
IMAGE_RE = re.compile(r"!\[[^\]]*\]\(([^)]+)\)")
LABEL_RE = re.compile(r"\\label\{([^}]+)\}")
EQREF_RE = re.compile(r"\\eqref\{([^}]+)\}")
DISPLAY_DOLLAR_RE = re.compile(r"(?<!\\)\$\$")
BEGIN_EQ_RE = re.compile(r"\\begin\{(equation\*?|align\*?|gather\*?)\}")
END_EQ_RE = re.compile(r"\\end\{(equation\*?|align\*?|gather\*?)\}")

FORBIDDEN_PATTERNS = [
    (re.compile("/" + "run" + "/" + "media/"), "local filesystem mount path"),
    (re.compile(r"/home/[a-zA-Z0-9._-]+/"), "local home path (/home/<user>/)"),
    (re.compile(r"/mnt/[0-9a-f-]{16,}"), "local UUID mount path (/mnt/...)"),
    (re.compile("hermes_signing_" + "key|BEGIN[A-Z ]*PRIVATE KEY"), "signing secret/key material"),
]


def strip_fenced_code(text: str) -> str:
    """Keep line structure while blanking out fenced code blocks and inline code spans."""
    out: list[str] = []
    in_fence = False
    fence_tok = ""
    for line in text.splitlines():
        m = FENCE_RE.match(line)
        if m:
            tok = m.group(1)
            if not in_fence:
                in_fence = True
                fence_tok = tok
            elif line.strip().startswith(fence_tok):
                in_fence = False
            out.append("")
            continue
        out.append("" if in_fence else re.sub(r"`[^`]+`", "", line))
    return "\n".join(out)


def slugify_heading(title: str) -> str:
    """Approximate Python-Markdown toc extension slug generation."""
    clean = re.sub(r"\{#([^}]+)\}\s*$", "", title)
    clean = re.sub(r"[`*_{}\[\]()#+.!?,:;\"'\\\\/$]", "", clean)
    clean = re.sub(r"\s+", "-", clean.strip().lower())
    clean = re.sub(r"-+", "-", clean).strip("-")
    return clean


def collect_anchors(md_path: Path) -> set[str]:
    text = strip_fenced_code(md_path.read_text(encoding="utf-8"))
    anchors: set[str] = set()
    counts: dict[str, int] = {}
    for line in text.splitlines():
        m = HEADING_RE.match(line)
        if not m:
            continue
        raw_title = m.group(2)
        explicit = re.search(r"\{#([^}]+)\}\s*$", raw_title)
        base = explicit.group(1) if explicit else slugify_heading(raw_title)
        if not base:
            continue
        idx = counts.get(base, 0)
        counts[base] = idx + 1
        anchors.add(base if idx == 0 else f"{base}_{idx}")
        if idx > 0:
            anchors.add(f"{base}-{idx}")
    return anchors


def resolve_target_md(src_file: Path, docs_root: Path, rel_path: str) -> Path | None:
    if not rel_path:
        return src_file
    candidate = (src_file.parent / rel_path).resolve()
    try:
        candidate.relative_to(docs_root.resolve())
    except ValueError:
        return None
    if candidate.is_file():
        return candidate
    if candidate.is_dir() and (candidate / "index.md").is_file():
        return candidate / "index.md"
    if not rel_path.endswith(".md"):
        with_ext = candidate.with_suffix(".md")
        if with_ext.is_file():
            return with_ext
        idx = candidate / "index.md"
        if idx.is_file():
            return idx
    return None


def lint_docs(docs_root: Path) -> int:
    md_files = sorted(docs_root.rglob("*.md"))
    anchor_cache = {p.resolve(): collect_anchors(p) for p in md_files}
    errors: list[str] = []

    links_checked = 0
    labels_checked = 0
    eqrefs_checked = 0

    for md_path in md_files:
        raw = md_path.read_text(encoding="utf-8")
        prose = strip_fenced_code(raw)

        # 1. Forbidden proprietary/local strings (scan full raw text)
        for pat, desc in FORBIDDEN_PATTERNS:
            if pat.search(raw):
                errors.append(f"{md_path}: forbidden {desc} detected")

        # 2. Math delimiters & AMS labels/eqrefs
        dollar_count = len(DISPLAY_DOLLAR_RE.findall(prose))
        if dollar_count % 2 != 0:
            errors.append(f"{md_path}: unbalanced '$$' display math delimiters ({dollar_count})")

        begins = BEGIN_EQ_RE.findall(prose)
        ends = END_EQ_RE.findall(prose)
        if begins != ends:
            errors.append(f"{md_path}: mismatched LaTeX math environments begin={begins} end={ends}")

        labels = set(LABEL_RE.findall(prose))
        eqrefs = EQREF_RE.findall(prose)
        labels_checked += len(labels)
        eqrefs_checked += len(eqrefs)
        for ref in eqrefs:
            if ref not in labels:
                errors.append(f"{md_path}: \\eqref{{{ref}}} has no matching \\label{{{ref}}} on the page")

        # Fail if any \eqref{...} appears outside $...$ / $$...$$ / \(...\) / equation env
        outside_math = re.sub(
            r"\\begin\{(?:equation\*?|align\*?|gather\*?)\}.*?\\end\{(?:equation\*?|align\*?|gather\*?)\}"
            r"|\$\$.*?\$\$"
            r"|(?<!\\)\$[^$\n]+\$"
            r"|\\\(.*?\\\)",
            "",
            prose,
            flags=re.DOTALL,
        )
        for bare_ref in EQREF_RE.findall(outside_math):
            errors.append(
                f"{md_path}: unwrapped \\eqref{{{bare_ref}}}; wrap as $\\eqref{{{bare_ref}}}$ for arithmatex/MathJax"
            )

        # 3. Internal Markdown links and images
        for target in LINK_RE.findall(prose):
            target = target.strip().split()[0]
            if target.startswith(("http://", "https://", "mailto:", "tel:")):
                continue
            links_checked += 1
            path_part, _, frag = target.partition("#")
            resolved = resolve_target_md(md_path, docs_root, path_part)
            if resolved is None:
                errors.append(f"{md_path}: broken internal link ({target})")
                continue
            if frag and resolved.suffix == ".md":
                if frag not in anchor_cache.get(resolved.resolve(), set()):
                    errors.append(f"{md_path}: broken anchor '#{frag}' in ({target})")

        for img_target in IMAGE_RE.findall(prose):
            img_target = img_target.strip().split()[0]
            if img_target.startswith(("http://", "https://", "data:")):
                continue
            links_checked += 1
            img_path = (md_path.parent / img_target).resolve()
            if not img_path.is_file():
                errors.append(f"{md_path}: missing image asset ({img_target})")

    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1

    print(
        f"Lint OK: {len(md_files)} pages, {links_checked} internal links, "
        f"{labels_checked} equation labels, {eqrefs_checked} \\eqref refs, 0 leaks."
    )
    return 0


def scan_portal_files(portal_root: Path) -> tuple[int, list[str]]:
    """Scan non-Markdown public portal files for forbidden paths, symbols, or secrets."""
    candidates: list[Path] = []
    for name in ("zensical.toml", "references.bib", "requirements.txt"):
        p = portal_root / name
        if p.is_file():
            candidates.append(p)
    wf_dir = portal_root / ".github" / "workflows"
    if wf_dir.is_dir():
        candidates.extend(sorted(wf_dir.glob("*.yml")))
    tut_dir = portal_root / "docs" / "assets" / "tutorials"
    if tut_dir.is_dir():
        candidates.extend(sorted(tut_dir.glob("*.scenespec.json")))
    bench_dir = portal_root / "benchmarks"
    if bench_dir.is_dir():
        results_dir = (bench_dir / "results").resolve()
        for p in sorted(bench_dir.rglob("*")):
            if not p.is_file():
                continue
            try:
                p.resolve().relative_to(results_dir)
                continue
            except ValueError:
                pass
            if p.suffix in {".py", ".jl", ".sh", ".md", ".toml", ".txt", ".json"}:
                candidates.append(p)
    scripts_dir = portal_root / "scripts"
    if scripts_dir.is_dir():
        for p in sorted(scripts_dir.rglob("*")):
            if not p.is_file():
                continue
            if p.name in {"lint_docs.py", "test_cookbook_snippets.jl"}:
                continue
            if p.suffix in {".py", ".jl", ".sh"}:
                candidates.append(p)

    errors: list[str] = []
    for path in candidates:
        raw = path.read_text(encoding="utf-8")
        for pat, desc in FORBIDDEN_PATTERNS:
            if pat.search(raw):
                errors.append(f"{path}: forbidden {desc} detected")
    return len(candidates), errors


def check_built_site(site_dir: Path) -> tuple[int, int, list[str]]:
    """Verify built HTML pages use subpath-safe relative URLs and all local assets exist."""
    site_root = site_dir.resolve()
    if not site_root.is_dir():
        return 0, 0, [f"{site_dir}: built site directory not found"]

    html_files = sorted(site_root.rglob("*.html"))
    errors: list[str] = []
    asset_exts = (".png", ".gif", ".mp4", ".json", ".css", ".js")
    root_abs_re = re.compile(r"""\b(?:src|href)="/(?:assets|stylesheets|javascripts)/""")
    asset_links = 0

    for html_path in html_files:
        raw = html_path.read_text(encoding="utf-8", errors="replace")
        for m in root_abs_re.finditer(raw):
            errors.append(f"{html_path}: root-absolute asset URL breaks subpath deploy ({m.group(0)})")

        for m in re.finditer(r'\b(?:src|href)="([^"]+)"', raw):
            url = m.group(1).strip()
            if not url or url.startswith(("http://", "https://", "//", "data:", "mailto:", "tel:", "#")):
                continue
            clean = url.split("#", 1)[0].split("?", 1)[0]
            if not clean:
                continue
            if clean.startswith("/"):
                if clean.startswith("/HERMES-Studio/"):
                    sub = clean.removeprefix("/HERMES-Studio/")
                    if sub.lower().endswith(asset_exts):
                        asset_links += 1
                        target = (site_root / sub).resolve()
                        if not target.is_file():
                            errors.append(f"{html_path}: missing built asset ({url}) -> {target}")
                    continue
                errors.append(f"{html_path}: unprefixed root-absolute link ({url}) breaks subpath deploy")
                continue
            if clean.lower().endswith(asset_exts):
                asset_links += 1
                target = (html_path.parent / clean).resolve()
                try:
                    target.relative_to(site_root)
                except ValueError:
                    errors.append(f"{html_path}: asset link escapes site root ({url})")
                    continue
                if not target.is_file():
                    errors.append(f"{html_path}: missing built asset ({url}) -> {target}")

    return len(html_files), asset_links, errors


def main() -> int:
    portal_root = Path(__file__).resolve().parents[1]
    parser = argparse.ArgumentParser(description="Lint docs_portal Markdown, math, links, and site build.")
    parser.add_argument("docs_dir", nargs="?", type=Path, default=portal_root / "docs")
    parser.add_argument(
        "--scan-portal",
        action="store_true",
        help="Also scan zensical.toml, workflows, benchmarks, tutorials JSON, and scripts for hygiene leaks.",
    )
    parser.add_argument(
        "--check-site",
        type=Path,
        default=None,
        help="Verify built static site HTML under this directory is subpath-safe with zero missing assets.",
    )
    args = parser.parse_args()

    rc = lint_docs(args.docs_dir)
    if args.scan_portal:
        scanned, portal_errs = scan_portal_files(portal_root)
        if portal_errs:
            for err in portal_errs:
                print(f"ERROR: {err}", file=sys.stderr)
            rc = 1
        else:
            print(f"Portal Hygiene OK: {scanned} non-Markdown public portal files scanned, 0 leaks.")

    if args.check_site is not None:
        html_count, asset_links, site_errs = check_built_site(args.check_site)
        if site_errs:
            for err in site_errs:
                print(f"ERROR: {err}", file=sys.stderr)
            rc = 1
        else:
            print(
                f"Site Subpath & Asset OK: {html_count} HTML pages, {asset_links} local asset refs verified, 0 root-absolute URLs."
            )

    return rc


if __name__ == "__main__":
    raise SystemExit(main())
