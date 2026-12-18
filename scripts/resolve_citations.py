#!/usr/bin/env python3
"""Synchronize or verify BibTeX-backed Markdown footnotes across ABM/docs_portal/docs.

Authors cite keys using standard Markdown footnotes matching keys in references.bib
(for example: [^kleinrock1975]). In --sync mode, this script appends or updates the
managed `<!-- BEGIN:BIB_FOOTNOTES --> ... <!-- END:BIB_FOOTNOTES -->` block on any
page that references BibTeX keys. In --check mode, it verifies that all cited keys
exist in references.bib (or have explicit manual definitions) and that managed blocks
match the canonical bibliography output.
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

BEGIN_MARKER = "<!-- BEGIN:BIB_FOOTNOTES -->"
END_MARKER = "<!-- END:BIB_FOOTNOTES -->"

ENTRY_START_RE = re.compile(r"@\w+\s*\{\s*([^,\s]+)\s*,")
FIELD_RE = re.compile(r"^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.+?)\s*,?\s*$")
FOOTNOTE_REF_RE = re.compile(r"\[\^([A-Za-z0-9_-]+)\]")
FOOTNOTE_DEF_LINE_RE = re.compile(r"^[ \t]*\[\^([A-Za-z0-9_-]+)\]:.*$", re.MULTILINE)
FENCE_RE = re.compile(r"^\s*(```|~~~)")
MANAGED_BLOCK_RE = re.compile(
    r"\n*<!-- BEGIN:BIB_FOOTNOTES -->.*?<!-- END:BIB_FOOTNOTES -->\s*$",
    re.DOTALL,
)


def clean_bib_value(raw: str) -> str:
    """Strip outer braces/quotes and normalize LaTeX accents for clean Markdown."""
    val = raw.strip().rstrip(",").strip()
    while (val.startswith("{") and val.endswith("}")) or (val.startswith('"') and val.endswith('"')):
        val = val[1:-1].strip()
    replacements = {
        r'{\"a}': "ä",
        r'{\"o}': "ö",
        r'{\"u}': "ü",
        r"{\'e}": "é",
        r"{\'a}": "á",
        r"\'e": "é",
        r"\'a": "á",
        r"\c{c}": "ç",
        r"\&": "&",
        "``": '"',
        "''": '"',
        "--": "–",
    }
    for old, new in replacements.items():
        val = val.replace(old, new)
    val = re.sub(r"[{}]", "", val)
    return " ".join(val.split())


def parse_bibtex(bib_path: Path) -> dict[str, dict[str, str]]:
    """Parse entries from a BibTeX file without external dependencies."""
    text = bib_path.read_text(encoding="utf-8")
    entries: dict[str, dict[str, str]] = {}
    current_key: str | None = None
    brace_depth = 0
    buf: list[str] = []

    for line in text.splitlines():
        if current_key is None:
            match = ENTRY_START_RE.match(line.strip())
            if match:
                current_key = match.group(1)
                brace_depth = line.count("{") - line.count("}")
                buf = []
            continue

        brace_depth += line.count("{") - line.count("}")
        if brace_depth <= 0:
            fields: dict[str, str] = {}
            joined = _join_multiline_fields(buf)
            for fline in joined:
                fmatch = FIELD_RE.match(fline)
                if fmatch:
                    fields[fmatch.group(1).lower()] = clean_bib_value(fmatch.group(2))
            entries[current_key] = fields
            current_key = None
            buf = []
        else:
            buf.append(line)

    return entries


def _join_multiline_fields(lines: list[str]) -> list[str]:
    merged: list[str] = []
    cur = ""
    depth = 0
    for line in lines:
        stripped = line.strip()
        if not stripped:
            continue
        cur = f"{cur} {stripped}".strip() if cur else stripped
        depth += line.count("{") - line.count("}")
        if depth <= 0 and (stripped.endswith(",") or "=" in cur):
            merged.append(cur)
            cur = ""
            depth = 0
    if cur:
        merged.append(cur)
    return merged


def format_citation(key: str, fields: dict[str, str]) -> str:
    """Format a parsed BibTeX record as a compact single-line Markdown footnote."""
    author = fields.get("author", "Unknown Author")
    year = fields.get("year", "n.d.")
    title = fields.get("title", key)
    venue = (
        fields.get("journal")
        or fields.get("booktitle")
        or fields.get("institution")
        or fields.get("publisher")
        or fields.get("series")
        or ""
    )
    details = []
    if fields.get("volume"):
        vol = f"Vol. {fields['volume']}"
        if fields.get("number"):
            vol += f"({fields['number']})"
        details.append(vol)
    if fields.get("pages"):
        details.append(f"pp. {fields['pages']}")

    parts = [f"{author} ({year}). *{title}*."]
    if venue:
        loc = f"{venue}" + (f", {', '.join(details)}" if details else "")
        parts.append(f"{loc}.")
    if fields.get("doi"):
        doi = fields["doi"]
        parts.append(f"[DOI: {doi}](https://doi.org/{doi})")
    elif fields.get("url"):
        url = fields["url"]
        parts.append(f"[{url}]({url})")
    return f"[^{key}]: " + " ".join(parts)


def strip_code_and_managed(text: str) -> str:
    """Remove fenced code blocks and any existing managed bibliography block."""
    without_managed = MANAGED_BLOCK_RE.sub("", text)
    out_lines: list[str] = []
    in_fence = False
    fence_tok = ""
    for line in without_managed.splitlines():
        m = FENCE_RE.match(line)
        if m:
            tok = m.group(1)
            if not in_fence:
                in_fence = True
                fence_tok = tok
            elif line.strip().startswith(fence_tok):
                in_fence = False
            continue
        if not in_fence:
            out_lines.append(line)
    return "\n".join(out_lines)


def build_managed_block(keys: list[str], bib: dict[str, dict[str, str]]) -> str:
    lines = [BEGIN_MARKER, "", "## References", ""]
    for key in keys:
        lines.append(format_citation(key, bib[key]))
    lines.extend(["", END_MARKER])
    return "\n".join(lines) + "\n"


def process_docs(docs_dir: Path, bib: dict[str, dict[str, str]], sync: bool) -> int:
    errors: list[str] = []
    cited_total = 0
    files_updated = 0

    for md_path in sorted(docs_dir.rglob("*.md")):
        raw = md_path.read_text(encoding="utf-8")
        body_no_code = strip_code_and_managed(raw)
        manual_defs = set(FOOTNOTE_DEF_LINE_RE.findall(body_no_code))
        body_refs_only = FOOTNOTE_DEF_LINE_RE.sub("", body_no_code)

        seen: list[str] = []
        for key in FOOTNOTE_REF_RE.findall(body_refs_only):
            if key in manual_defs:
                continue
            if key not in bib:
                errors.append(f"{md_path}: unknown citation key [^{key}] missing from references.bib")
                continue
            if key not in seen:
                seen.append(key)

        cited_total += len(seen)
        base_text = MANAGED_BLOCK_RE.sub("", raw).rstrip()
        expected = base_text + ("\n\n" + build_managed_block(seen, bib) if seen else "\n")

        if raw != expected:
            if sync:
                md_path.write_text(expected, encoding="utf-8")
                files_updated += 1
            else:
                errors.append(f"{md_path}: managed bibliography footnotes out of sync (run resolve_citations.py --sync)")

    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1

    action = f"updated {files_updated} file(s)" if sync else "all citations in sync"
    print(f"Citations OK: {cited_total} BibTeX citation(s) verified; {action}.")
    return 0


def main() -> int:
    portal_root = Path(__file__).resolve().parents[1]
    parser = argparse.ArgumentParser(description="Verify or sync BibTeX footnotes in docs_portal.")
    parser.add_argument("--bib", type=Path, default=portal_root / "references.bib")
    parser.add_argument("--docs", type=Path, default=portal_root / "docs")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true", help="Fail if citations are missing or stale.")
    mode.add_argument("--sync", action="store_true", help="Write/update managed bibliography footnotes.")
    args = parser.parse_args()

    bib = parse_bibtex(args.bib)
    if not bib:
        print(f"ERROR: no BibTeX entries parsed from {args.bib}", file=sys.stderr)
        return 1
    return process_docs(args.docs, bib, sync=args.sync)


if __name__ == "__main__":
    raise SystemExit(main())
