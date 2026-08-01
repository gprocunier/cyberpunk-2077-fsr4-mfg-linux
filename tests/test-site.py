#!/usr/bin/env python3
"""Dependency-free validation for the landing page and Jekyll documents."""

from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlparse


ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
ROUTES = {
    "runbook/": ("runbook.md", "/runbook/", "RUNBOOK.md"),
    "journal/": ("journal.md", "/journal/", "JOURNAL.md"),
    "agent-guide/": ("agent-guide.md", "/agent-guide/", "ADAPTATION.md"),
}


class SiteParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.local_targets: list[str] = []
        self.ids: list[str] = []
        self.image_errors: list[str] = []

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        values = dict(attrs)
        if values.get("id"):
            self.ids.append(values["id"] or "")
        if tag == "a" and values.get("href"):
            self._record(values["href"] or "")
        if tag == "link" and values.get("href"):
            self._record(values["href"] or "")
        if tag == "img":
            source = values.get("src")
            alt = values.get("alt")
            if not source:
                self.image_errors.append("image without src")
            else:
                self._record(source)
            if not alt or not alt.strip():
                self.image_errors.append(f"image without useful alt text: {source}")

    def _record(self, target: str) -> None:
        parsed = urlparse(target)
        if parsed.scheme or parsed.netloc or target.startswith("#"):
            return
        self.local_targets.append(parsed.path)


def main() -> None:
    index = (DOCS / "index.html").read_text(encoding="utf-8")
    readme = (ROOT / "README.md").read_text(encoding="utf-8")
    journal = (ROOT / "JOURNAL.md").read_text(encoding="utf-8")
    parser = SiteParser()
    parser.feed(index)
    parser.close()

    failures: list[str] = list(parser.image_errors)
    for target in parser.local_targets:
        if not target:
            continue
        route = ROUTES.get(target)
        exists = (DOCS / route[0]).is_file() if route else (DOCS / target).is_file()
        if not exists:
            failures.append(f"missing local site target: {target}")

    duplicates = sorted({item for item in parser.ids if parser.ids.count(item) > 1})
    failures.extend(f"duplicate id: {item}" for item in duplicates)

    css = (DOCS / "style.css").read_text(encoding="utf-8")
    if css.count("{") != css.count("}"):
        failures.append("unbalanced CSS braces")

    for required in (
        "returns to the main menu",
        "restores Cyberpunk's original Streamline files after exit",
    ):
        if required not in index:
            failures.append(f"validated lifecycle outcome is missing: {required}")

    if "DisableHudless=true" not in journal:
        failures.append("menu-transition fix is missing from the troubleshooting journal")

    for phase in range(1, 11):
        anchor = f'id="phase-{phase}"'
        index_link = f'](#phase-{phase})'
        if journal.count(anchor) != 1:
            failures.append(f"journal must contain exactly one stable anchor: phase-{phase}")
        if index_link not in journal:
            failures.append(f"journal phase index is missing: phase-{phase}")

    rationale_requirements = (
        'id="why-mfg"',
        "Threadripper 1950X",
        "MFG does not move simulation",
        "34–53 FPS",
        "102–159 FPS",
        "qualified intended Path Tracing",
        "response and CPU-side stutter remain tied to the base rate",
    )
    for required in rationale_requirements:
        if required not in index:
            failures.append(f"platform rationale is missing: {required}")

    public_copy = (index + "\n" + readme).lower()
    for phrase in (
        "game changer",
        "not merely that the game launches",
        "the short version",
        "raw performance problem",
        "bounded fix",
        "remaining repeatable failure",
        "resolved that transition crash",
        "disablehudless=true",
        "revolutionary",
        "seamlessly",
    ):
        if phrase in public_copy:
            failures.append(f"promotional or debugging-style copy remains: {phrase}")

    layout = (DOCS / "_layouts" / "document.html").read_text(encoding="utf-8")
    for required in ("{{ content }}", "relative_url", "page.canonical_source"):
        if required not in layout:
            failures.append(f"document layout is missing: {required}")

    config = (DOCS / "_config.yml").read_text(encoding="utf-8")
    if "baseurl: /cyberpunk-2077-fsr4-mfg-linux" not in config:
        failures.append("project Pages baseurl is missing")

    for route, (filename, permalink, canonical) in ROUTES.items():
        page = (DOCS / filename).read_text(encoding="utf-8")
        if not page.startswith("---\n") or "\n---\n" not in page[4:]:
            failures.append(f"invalid front matter: {filename}")
            continue
        _, metadata, body = page.split("---\n", 2)
        expected_metadata = (
            "layout: document",
            f"permalink: {permalink}",
            f"canonical_source: {canonical}",
        )
        for field in expected_metadata:
            if field not in metadata:
                failures.append(f"{filename} is missing metadata: {field}")
        if not body.strip():
            failures.append(f"empty Pages document: {filename}")
        if f'href="{route}"' not in index:
            failures.append(f"landing page does not link to {route}")

    if failures:
        raise SystemExit("\n".join(f"FAIL: {item}" for item in failures))
    print("PASS: static site checks")


if __name__ == "__main__":
    main()
