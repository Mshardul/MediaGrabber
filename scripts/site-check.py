"""Checks that the product site has no dead link, missing file or wrong download name."""

import re
import struct
import subprocess
import sys
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlsplit

PAGE_ADDRESS = "https://mshardul.github.io/MediaGrabber/"
CARD_SIZE = (1200, 630)
SITE_ROOT = urlsplit(PAGE_ADDRESS).path
DOWNLOAD = re.compile(r"/releases/latest/download/([^/?#]+\.dmg)$")
ELSEWHERE = re.compile(r"^([a-z][a-z0-9+.-]*:|//)", re.IGNORECASE)
BLOCK_COMMENT = re.compile(r"/\*.*?\*/", re.DOTALL)
# A quoted address is consumed whole, so a url() inside an embedded picture is not matched again.
CSS_URL = re.compile(r"""url\(\s*(?:"([^"]*)"|'([^']*)'|([^'")\s]+))\s*\)""")
JS_IMPORT = re.compile(r"""(?:\bfrom\s+|\bimport\s*\(?\s*)['"]([^'"]+)['"]""")


class Page(HTMLParser):
    def __init__(self):
        super().__init__()
        self.links = []
        self.ids = set()
        self.card = None
        self.placeholders = 0

    def handle_starttag(self, tag, attrs):
        values = dict(attrs)
        if "shot" in (values.get("class") or "").split():
            self.placeholders += 1
        if values.get("id"):
            self.ids.add(values["id"])
        if tag == "meta" and values.get("property") == "og:image":
            self.card = values.get("content") or ""
        for name in ("href", "src"):
            if name in values:
                self.links.append(values[name] or "")


def release_assets():
    script = Path(__file__).resolve().parent / "release-assets.sh"
    listed = subprocess.run(
        ["bash", str(script), "allowed", "0.0.0"], check=True, capture_output=True, text=True
    )
    return set(listed.stdout.split())


def target_of(site, source, link):
    path = re.split(r"[?#]", link, maxsplit=1)[0]
    if path.startswith(SITE_ROOT):
        target = site / path[len(SITE_ROOT) :]
    elif path.startswith("/"):
        return None
    else:
        target = source.parent / path if path else source
    return target.resolve()


def missing_file(site, source, link):
    target = target_of(site, source, link)
    if target is None:
        return f"path from the server root does not work on the published page: {link}"
    if not target.is_relative_to(site.resolve()) or not target.exists():
        return f"missing file {link}"
    return None


def check_link(site, source, link, pages, assets):
    if link in ("", "#"):
        return "empty link"
    download = DOWNLOAD.search(link)
    if download and download.group(1) not in assets:
        return f"the release carries no {download.group(1)}"
    if ELSEWHERE.match(link):
        return None
    problem = missing_file(site, source, link)
    if problem:
        return problem
    target = target_of(site, source, link)
    if target.is_dir():
        target = target / "index.html"
        if not target.is_file():
            return f"no page at {link}"
    fragment = link.partition("#")[2]
    if fragment and target in pages and fragment not in pages[target].ids:
        return f"no element with the id of {link}"
    return None


def check_card(site, card):
    if card is None or not card.startswith(PAGE_ADDRESS):
        return None
    name = card[len(PAGE_ADDRESS) :]
    picture = site / name
    if not picture.is_file():
        return f"missing share card {name}"
    header = picture.read_bytes()[:24]
    if (
        len(header) < 24
        or header[:8] != b"\x89PNG\r\n\x1a\n"
        or struct.unpack(">II", header[16:24]) != CARD_SIZE
    ):
        return f"share card {name} is not a 1200x630 PNG"
    return None


def problems(site, publishing):
    assets = release_assets()
    pages = {}
    for source in sorted(site.rglob("*.html")):
        page = Page()
        page.feed(source.read_text(encoding="utf-8"))
        pages[source.resolve()] = page
    for path, page in pages.items():
        source = site / path.relative_to(site.resolve())
        for link in page.links:
            yield source, check_link(site, source, link, pages, assets)
        yield source, check_card(site, page.card)
        if publishing and page.placeholders:
            yield source, f"{page.placeholders} placeholder picture(s) still on the page"
    for pattern, references in (("*.css", CSS_URL), ("*.js", JS_IMPORT)):
        for source in sorted(site.rglob(pattern)):
            for match in references.finditer(
                BLOCK_COMMENT.sub("", source.read_text(encoding="utf-8"))
            ):
                link = next((group for group in match.groups() if group), "")
                if not link.startswith("#") and not ELSEWHERE.match(link):
                    yield source, missing_file(site, source, link)


def main():
    arguments = sys.argv[1:]
    publishing = "--publishing" in arguments
    sites = [argument for argument in arguments if argument != "--publishing"]
    if len(sites) != 1 or not Path(sites[0], "index.html").is_file():
        print(
            "usage: site-check.py [--publishing] <site directory holding index.html>",
            file=sys.stderr,
        )
        return 1
    site = Path(sites[0])
    found = [
        f"{source.relative_to(site)}: {problem}"
        for source, problem in problems(site, publishing)
        if problem
    ]
    for line in found:
        print(line, file=sys.stderr)
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
