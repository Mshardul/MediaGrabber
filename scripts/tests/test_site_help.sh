#!/usr/bin/env bash
# Keeps Help quoting exactly the sentences a failed row shows — run: scripts/tests/test_site_help.sh [python]
set -euo pipefail

repo="$(cd "$(dirname "$0")/../.." && pwd)"
py="${1:-$repo/.venv/bin/python}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

"$py" "$repo/scripts/site-build.py" "$work/site"

"$py" - "$repo" "$work/site/help/index.html" <<'PY'
import re
import sys
from html.parser import HTMLParser
from pathlib import Path

repo, built = Path(sys.argv[1]), Path(sys.argv[2])
LITERAL = re.compile(r'"((?:[^"\\\n]|\\.)*)"')


def source(path, start, end):
    text = (repo / path).read_text(encoding="utf-8")
    text = text[text.index(start) :]
    text = text[: text.index(end)]
    # A sentence split over lines with + is one sentence.
    text = re.sub(r'"\s*\+\s*"', "", text)
    found = {literal for literal in LITERAL.findall(text) if literal.endswith(".")}
    if not found or any("\\(" in sentence for sentence in found):
        sys.exit(f"FAIL - no fixed sentences found in {path}")
    return found


class Messages(HTMLParser):
    def __init__(self):
        super().__init__()
        self.text = None
        self.found = set()

    def handle_starttag(self, tag, attrs):
        if "msg" in (dict(attrs).get("class") or "").split():
            self.text = ""

    def handle_data(self, data):
        if self.text is not None:
            self.text += data

    def handle_endtag(self, tag):
        if self.text is not None and tag == "span":
            self.found.add(self.text.strip())
            self.text = None


wanted = source(
    "Sources/GrabberKit/Download/FailurePresentation.swift",
    "private static func sentence(for errorClass",
    "\n    ]",
)
page = Messages()
page.feed(built.read_text(encoding="utf-8"))

for label, sentences in (("missing from Help", wanted - page.found), ("not in the app", page.found - wanted)):
    for sentence in sorted(sentences):
        print(f"FAIL - {label}: {sentence}")
if wanted != page.found:
    sys.exit(1)
print(f"ok   - Help quotes all {len(wanted)} sentences\n\nall tests passed")
PY
