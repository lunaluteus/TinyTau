#!/usr/bin/env python3
"""Rewrite roadmap links in doc-gen4 HTML and optionally check site links."""

import argparse
import re
import sys
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import quote, unquote, urljoin, urlsplit

EXT_RE = re.compile(r"^([^?#]+)\.(?:qmd|md)(?=[?#]|$)")
SITE_SENTINEL = "/__tinytau_site__/"


class Page(HTMLParser):
    """Collect link targets, metadata link targets, and anchor names from HTML."""

    def __init__(self) -> None:
        super().__init__()
        self.links: set[str] = set()
        self.meta_links: set[str] = set()
        self.anchors: set[str] = set()
        self._div_stack: list[bool] = []
        self._meta_depth = 0

    def _record_attrs(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        attributes = dict(attrs)
        if anchor := attributes.get("id"):
            self.anchors.add(anchor)
        if tag == "a":
            if anchor := attributes.get("name"):
                self.anchors.add(anchor)
            if href := attributes.get("href"):
                self.links.add(href)
                if self._meta_depth > 0:
                    self.meta_links.add(href)

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        if tag == "div":
            attributes = dict(attrs)
            classes = (attributes.get("class") or "").split()
            is_meta = "tinytau-meta" in classes
            self._div_stack.append(is_meta)
            if is_meta:
                self._meta_depth += 1
        self._record_attrs(tag, attrs)

    def handle_startendtag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        self._record_attrs(tag, attrs)

    def handle_endtag(self, tag: str) -> None:
        if tag == "div" and self._div_stack:
            if self._div_stack.pop():
                self._meta_depth -= 1


def rewrite_html(
    html: str,
    rel_prefix: str,
    docs_root_prefix: str | None = None,
    roadmap_subdir: str = "roadmap",
) -> str:
    """Rewrite /roadmap/ and doc-gen4-prefixed ../roadmap/ links into relative .html links."""
    if docs_root_prefix is None:
        docs_root_prefix = rel_prefix[3:] + "./" if rel_prefix.startswith("../") else "./"
    roadmap_dir = roadmap_subdir.strip("/")
    href_re = re.compile(
        rf"""href=(["'])(?:(?:(?:\.\./)*\./)?/|{re.escape(docs_root_prefix)}\.\./){re.escape(roadmap_dir)}/([^"']*)\1"""
    )

    def replace(match: re.Match[str]) -> str:
        quote_char = match.group(1)
        target = EXT_RE.sub(r"\1.html", match.group(2))
        return f"href={quote_char}{rel_prefix}{roadmap_dir}/{target}{quote_char}"

    return href_re.sub(replace, html)


def is_external_href(href: str) -> bool:
    """Return True if href is an external or non-file URL."""
    raw = urlsplit(href)
    return bool(raw.scheme or raw.netloc or href.startswith("//"))


def check_link(
    href: str, source: Path, site_dir: Path, anchors: dict[Path, set[str]]
) -> str | None:
    """Validate one local link target and optional fragment anchor under site_dir."""
    if is_external_href(href):
        return None

    base = SITE_SENTINEL + quote(source.as_posix())
    resolved = urlsplit(urljoin(base, href))
    if not resolved.path.startswith(SITE_SENTINEL):
        return f"{source}: {href} (link escapes site root)"

    relative = Path(unquote(resolved.path[len(SITE_SENTINEL) :]))
    if relative.is_absolute() or ".." in relative.parts:
        return f"{source}: {href} (link escapes site root)"

    target = site_dir / relative
    if target.is_dir() or resolved.path.endswith("/"):
        target /= "index.html"
    if not target.is_file():
        return f"{source}: {href} (missing page {target.relative_to(site_dir)})"

    if resolved.fragment and target.suffix.lower() in {".htm", ".html"}:
        if target not in anchors:
            target_page = Page()
            target_page.feed(target.read_text(encoding="utf-8", errors="surrogateescape"))
            anchors[target] = target_page.anchors
        fragment = unquote(resolved.fragment)
        if fragment not in anchors[target] and resolved.fragment not in anchors[target]:
            return f"{source}: {href} (missing anchor #{fragment})"

    return None


def _is_roadmap_link(href: str, source: Path, roadmap_parts: tuple[str, ...]) -> bool:
    if is_external_href(href):
        return False
    raw = urlsplit(href)
    raw_parts = Path(unquote(raw.path)).parts
    if roadmap_parts and all(part in raw_parts for part in roadmap_parts):
        return True
    resolved = urlsplit(urljoin(SITE_SENTINEL + quote(source.as_posix()), href))
    if resolved.path.startswith(SITE_SENTINEL):
        rel_parts = Path(unquote(resolved.path[len(SITE_SENTINEL) :])).parts
        return rel_parts[: len(roadmap_parts)] == roadmap_parts
    return False


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--site-dir", default="_site", type=Path)
    parser.add_argument("--docs-subdir", default="docs")
    parser.add_argument("--roadmap-subdir", default="roadmap")
    parser.add_argument(
        "--check",
        action="store_true",
        help="Verify doc-to-roadmap links and .tinytau-meta links in rendered HTML",
    )
    args = parser.parse_args()

    site_dir = args.site_dir
    docs_dir = site_dir / args.docs_subdir
    roadmap_subdir = args.roadmap_subdir.strip("/")
    roadmap_dir = site_dir / roadmap_subdir
    roadmap_parts = Path(roadmap_subdir).parts

    if not docs_dir.is_dir():
        if args.check:
            print(f"Missing docs directory: {docs_dir}", file=sys.stderr)
            return 1
        return 0
    if args.check and not roadmap_dir.is_dir():
        print(f"Missing roadmap directory: {roadmap_dir}", file=sys.stderr)
        return 1

    failures: list[str] = []
    anchors: dict[Path, set[str]] = {}

    for html_path in sorted(docs_dir.rglob("*.html")):
        source = html_path.relative_to(site_dir)
        rel_prefix = "../" * (len(source.parts) - 1)
        docs_depth = len(html_path.relative_to(docs_dir).parts) - 1
        docs_root_prefix = ("../" * docs_depth) + "./"
        original = html_path.read_text(encoding="utf-8", errors="surrogateescape")
        updated = rewrite_html(original, rel_prefix, docs_root_prefix, roadmap_subdir)
        if updated != original:
            html_path.write_text(updated, encoding="utf-8", errors="surrogateescape")
        if args.check and roadmap_subdir in updated:
            page = Page()
            page.feed(updated)
            for href in sorted(page.links):
                if _is_roadmap_link(href, source, roadmap_parts):
                    if err := check_link(href, source, site_dir, anchors):
                        failures.append(err)

    if args.check:
        for html_path in sorted(roadmap_dir.rglob("*.html")):
            html_text = html_path.read_text(encoding="utf-8", errors="surrogateescape")
            if "tinytau-meta" not in html_text:
                continue
            source = html_path.relative_to(site_dir)
            page = Page()
            page.feed(html_text)
            for href in sorted(page.meta_links):
                if err := check_link(href, source, site_dir, anchors):
                    failures.append(err)

    for failure in failures:
        print(failure, file=sys.stderr)
    return int(bool(failures))


if __name__ == "__main__":
    sys.exit(main())
