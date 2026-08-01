#!/usr/bin/env python3
"""Synchronize the canonical Markdown guides into Jekyll Pages sources."""

from __future__ import annotations

import argparse
import json
from dataclasses import dataclass
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent


@dataclass(frozen=True)
class Page:
    source: str
    target: str
    title: str
    eyebrow: str
    description: str
    permalink: str


PAGES = (
    Page(
        source="RUNBOOK.md",
        target="docs/runbook.md",
        title="Known-good Fedora/Proton runbook",
        eyebrow="Runbook",
        description="A rollback-first recipe for reproducing the tested Cyberpunk 2077 FSR 4.1.1 and MFG deployment.",
        permalink="/runbook/",
    ),
    Page(
        source="JOURNAL.md",
        target="docs/journal.md",
        title="Troubleshooting journal",
        eyebrow="Journal",
        description="The tested paths, failed assumptions, controlled comparisons, and final lifecycle fix.",
        permalink="/journal/",
    ),
    Page(
        source="ADAPTATION.md",
        target="docs/agent-guide.md",
        title="Adaptation guide for operators and agents",
        eyebrow="Agent guide",
        description="Inputs, invariants, decision points, and evidence requirements for adapting the deployment safely.",
        permalink="/agent-guide/",
    ),
)


def canonical_body(source: Path) -> str:
    lines = source.read_text(encoding="utf-8").splitlines(keepends=True)
    if not lines or not lines[0].startswith("# "):
        raise ValueError(f"canonical document must begin with one H1: {source}")
    return "".join(lines[1:]).lstrip("\n")


def render(page: Page) -> str:
    source = ROOT / page.source
    metadata = (
        "---\n"
        "layout: document\n"
        f"title: {json.dumps(page.title)}\n"
        f"eyebrow: {json.dumps(page.eyebrow)}\n"
        f"description: {json.dumps(page.description)}\n"
        f"permalink: {page.permalink}\n"
        f"canonical_source: {page.source}\n"
        "---\n"
        f"<!-- Canonical source: ../{page.source}. Run scripts/sync_pages_docs.py --write after edits. -->\n\n"
    )
    return metadata + canonical_body(source)


def synchronize(*, write: bool) -> int:
    drifted: list[str] = []
    for page in PAGES:
        target = ROOT / page.target
        expected = render(page)
        actual = target.read_text(encoding="utf-8") if target.exists() else None
        if actual == expected:
            continue
        if write:
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(expected, encoding="utf-8")
            print(f"UPDATED: {page.target}")
        else:
            drifted.append(page.target)

    if drifted:
        for target in drifted:
            print(f"DRIFT: {target}")
        print("Run scripts/sync_pages_docs.py --write and review the result.")
        return 1

    print("PASS: Pages documents match their canonical Markdown sources")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true", help="fail if Pages sources are stale")
    mode.add_argument("--write", action="store_true", help="update Pages sources")
    args = parser.parse_args()
    return synchronize(write=args.write)


if __name__ == "__main__":
    raise SystemExit(main())
