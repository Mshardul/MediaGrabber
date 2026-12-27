#!/usr/bin/env bash
# Tests for site-build.py — run: scripts/tests/test_site_build.sh [python]
set -euo pipefail

repo="$(cd "$(dirname "$0")/../.." && pwd)"
py="${1:-$repo/.venv/bin/python}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
out="$work/site"

"$py" "$repo/scripts/site-build.py" "$out"
touch "$out/stale.txt"
"$py" "$repo/scripts/site-build.py" "$out"

mkdir "$work/other"
touch "$work/other/keep.txt"
if "$py" "$repo/scripts/site-build.py" "$work/other" 2>/dev/null; then
    echo "FAIL - a folder that is not an earlier build is not emptied"
    exit 1
fi

"$py" "$repo/scripts/site-check.py" "$out"

"$py" - "$repo" "$out" <<'PY'
import re
import sys
from html import unescape
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urljoin

repo, out = Path(sys.argv[1]), Path(sys.argv[2])
BASE = "https://mshardul.github.io/MediaGrabber/"
NAMES = {
    "index.html": ("", "MediaGrabber: free Mac app"),
    "help/index.html": ("help/", "Help · MediaGrabber"),
    "privacy/index.html": ("privacy/", "Privacy · MediaGrabber"),
    "about/index.html": ("about/", "About the developer · MediaGrabber"),
    "404.html": ("404.html", "Page not found · MediaGrabber"),
}
failures = []


def check(name, passed):
    print(("ok   - " if passed else "FAIL - ") + name)
    if not passed:
        failures.append(name)


class Page(HTMLParser):
    def __init__(self, address):
        super().__init__()
        self.address = address
        self.region = None
        self.shared = {"header": [], "footer": []}
        self.navs = {"header": [], "footer": []}
        self.current = []
        self.in_nav = False
        self.in_menu = False
        self.label = None
        self.meta = {}
        self.local = []

    def handle_starttag(self, tag, attrs):
        values = dict(attrs)
        for name in ("href", "src"):
            if name in values and ":" not in values[name]:
                self.local.append(values[name])
        if tag == "meta":
            self.meta[values.get("property") or values.get("name")] = values.get("content")
        if tag in self.shared:
            self.region = tag
        if self.region is None:
            return
        current = values.pop("aria-current", None)
        if "href" in values:
            values["href"] = urljoin(self.address, values["href"])
        if "src" in values:
            values["src"] = urljoin(self.address, values["src"])
        if current == "page":
            self.current.append(values.get("href"))
        self.shared[self.region].append((tag, sorted(values.items())))
        self.in_menu = self.in_menu or tag == "details"
        self.in_nav = self.in_nav or tag == "nav"
        if tag == "a" and self.in_nav and not self.in_menu:
            self.label = ""

    def handle_data(self, data):
        if self.label is not None:
            self.label += data
        if self.region and data.strip():
            self.shared[self.region].append(("text", data.strip()))

    def handle_endtag(self, tag):
        if tag == "a" and self.label is not None:
            self.navs[self.region].append(self.label.strip())
            self.label = None
        if tag == "nav":
            self.in_nav = False
        if tag == "details":
            self.in_menu = False
        if tag == self.region:
            self.region = None


html = {name: (out / name).read_text(encoding="utf-8") for name in NAMES}
pages = {}
for name, (path, _) in NAMES.items():
    pages[name] = Page(BASE + path)
    pages[name].feed(html[name])

for asset in ("css/base.css", "js/main.js", "assets/share-card.png"):
    check(f"{asset} is built", (out / asset).is_file())
check("a stale file is removed by the next build", not (out / "stale.txt").exists())

home = pages["index.html"]
for name, page in pages.items():
    path, title = NAMES[name]
    check(f"{name}: same header and footer as home", page.shared == home.shared)
    check(
        f"{name}: header links",
        page.navs["header"] == ["Features", "Install", "FAQ", "Help", "Privacy", "Developer"],
    )
    check(
        f"{name}: footer links",
        page.navs["footer"]
        == ["Features", "Install", "FAQ", "Help", "Privacy", "About the developer", "Source code"],
    )
    own = BASE + path
    listed = path in ("help/", "privacy/", "about/")
    check(
        f"{name}: the current page is marked",
        set(page.current) == ({own} if listed else set()),
    )
    found = re.search(r"<title>(.*?)</title>", html[name], re.DOTALL)
    check(f"{name}: its own title", bool(found) and found[1].strip() == title)
    check(f"{name}: sharing address", page.meta.get("og:url") == own)
    check(f"{name}: share card", page.meta.get("og:image") == BASE + "assets/share-card.png")
    check(
        f"{name}: looks are set in stylesheets only",
        not re.search(r"<style|\sstyle=|<svg[^>]*\s(?:width|height|fill|stroke)=", html[name]),
    )
    leaving = [
        tag
        for tag in re.findall(r"<a\b[^>]*?href=\"https?://[^>]*>", html[name])
        if "/releases/latest/download/" not in tag and "data-mail" not in tag
    ]
    check(f"{name}: links off the site open in a new tab", all('target="_blank"' in tag for tag in leaving))
    check(
        f"{name}: a skip link leads to the content",
        '<a class="skip" href="#main">Skip to content</a>' in html[name] and 'id="main"' in html[name],
    )
    check(f"{name}: the theme button says which theme is on", 'aria-label="Theme: Aurora"' in html[name])
    check(f"{name}: no email address", "shardullingwal94@gmail.com" not in html[name])
descriptions = [page.meta.get("description") for page in pages.values()]
check("each page has its own description", len(set(descriptions)) == len(descriptions))

notes = (repo / "PRIVACY.md").read_text(encoding="utf-8")
privacy = html["privacy/index.html"]
content = privacy[privacy.index("<main") : privacy.index("</main>")]
titles = re.findall(r"^## ", notes, re.MULTILINE)
bullets = re.findall(r"^\s*- ", notes, re.MULTILINE)
check("privacy: one section per heading", content.count("<section") == len(titles))
check("privacy: every bullet", content.count("<li>") == len(bullets))
check("privacy: angle brackets are escaped", "&lt;job-id&gt;" in content)
check("home links to the privacy page", 'href="privacy/">See the full privacy notes' in html["index.html"])

about = " ".join(unescape(html["about/index.html"]).split())
LETTER = (
    "Hey, thanks for stopping by.",
    "I'm Shardul. I live in Dehradun, in the north of India, close enough to the mountains to be easily distracted by them. I like the moment something I imagined starts working in front of me. MediaGrabber came out of chasing that moment: a hobby project I build in my own time, mostly because I enjoy it and partly because I wanted it to exist.",
    "I've been a backend engineer for over seven years, in teams small and large. The work I enjoy most starts with a blank page and ends with something people use every day. I write down what it should do before building it, test it properly, and stay around to fix what I got wrong.",
    "I've never quite stopped being a student. Engineering came first, then a master's at IIIT Bangalore, and now an executive MBA at IIM Kashipur alongside the day job. Code taught me how to make something. The MBA keeps asking harder questions: should it exist, who needs it, and what happens next?",
    "My inbox is open for bug reports, ideas, book suggestions and chess challenges. If MediaGrabber misbehaved, tell me what happened and I'll take a look. If it worked nicely, I'd like to hear that too. Pick whichever icon suits you and drop me a line.",
)
for paragraph in LETTER:
    check(f"about: {paragraph[:40]}", paragraph in about)
for link in (
    "https://mshardul.github.io/",
    "https://www.linkedin.com/in/mshardul/",
    "https://github.com/Mshardul",
    "https://medium.com/@mshardul",
):
    check(f"about: links to {link}", f'href="{link}"' in about)

missing = pages["404.html"]
check(
    "404: local paths start at the published folder",
    all(link.startswith(("/MediaGrabber/", "#")) for link in missing.local),
)
for link in ("/MediaGrabber/", "/MediaGrabber/help/"):
    check(f"404: links to {link}", link in missing.local)

if failures:
    print(f"\n{len(failures)} test(s) failed")
    sys.exit(1)
print("\nall tests passed")
PY
