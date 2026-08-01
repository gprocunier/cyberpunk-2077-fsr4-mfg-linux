#!/usr/bin/env python3
"""Small dependency-free validation for the static Pages entry point."""

from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlparse


ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"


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
    parser = SiteParser()
    parser.feed((DOCS / "index.html").read_text(encoding="utf-8"))
    parser.close()

    failures: list[str] = list(parser.image_errors)
    for target in parser.local_targets:
        if target and not (DOCS / target).is_file():
            failures.append(f"missing local site target: {target}")

    duplicates = sorted({item for item in parser.ids if parser.ids.count(item) > 1})
    failures.extend(f"duplicate id: {item}" for item in duplicates)

    css = (DOCS / "style.css").read_text(encoding="utf-8")
    if css.count("{") != css.count("}"):
        failures.append("unbalanced CSS braces")

    if failures:
        raise SystemExit("\n".join(f"FAIL: {item}" for item in failures))
    print("PASS: static site checks")


if __name__ == "__main__":
    main()
