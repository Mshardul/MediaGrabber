#!/usr/bin/env bash
# Tests for site-check.py — run: scripts/tests/test_site.sh [python]
set -euo pipefail

repo="$(cd "$(dirname "$0")/../.." && pwd)"
py="${1:-$repo/.venv/bin/python}"
checker="$repo/scripts/site-check.py"
work="$(mktemp -d)"
trap 'rm -rf "$work" 2>/dev/null || true' EXIT
fails=0
card='https://mshardul.github.io/MediaGrabber/assets/share-card.png'
releases='https://github.com/Mshardul/MediaGrabber/releases/latest/download'

# Writes only a PNG signature and header, which is all a size check reads.
png() {
    "$py" -c 'import struct, sys
path, width, height = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + struct.pack(">I4sII", 13, b"IHDR", width, height))' "$@"
}

clean_site() {
    local site="$work/site"
    rm -rf "$site"
    mkdir -p "$site/css" "$site/js" "$site/assets" "$site/help" "$site/empty"
    printf '<!doctype html>\n<p id="private">Text</p>\n<a href="../#first">Home</a>\n' >"$site/help/index.html"
    png "$site/assets/share-card.png" 1200 630
    png "$site/assets/shot.png" 10 10
    printf '@font-face { src: url("../assets/shot.png") }\nbody { background: url(data:image/png;base64,AA) }\n' >"$site/css/base.css"
    printf "import { start } from './theme.js'\nstart()\n" >"$site/js/main.js"
    printf 'export function start() {}\n' >"$site/js/theme.js"
    cat >"$site/index.html" <<HTML
<!doctype html>
<meta property="og:image" content="$card">
<link rel="stylesheet" href="css/base.css">
<script type="module" src="js/main.js"></script>
<a href="./">Home</a>
<a href="#first">First</a>
<a href="https://example.com/">Elsewhere</a>
<a href="$releases/MediaGrabber.dmg">Download</a>
<p id="first">Text</p>
<img src="assets/shot.png" alt="">
HTML
}

run_checker() {
    status=0
    "$py" "$checker" "$@" "$work/site" >"$work/output" 2>&1 || status=$?
}

report() {
    if [ "$1" = ok ]; then
        printf 'ok   - %s\n' "$2"
    else
        printf 'FAIL - %s\n' "$2"
        cat "$work/output"
        fails=$((fails + 1))
    fi
}

passes() {
    run_checker
    if [ "$status" = 0 ]; then report ok "$1"; else report no "$1"; fi
}

rejects() {
    run_checker
    if [ "$status" = 1 ] && grep -qF -- "$2" "$work/output"; then report ok "$1"; else report no "$1"; fi
}

add() {
    printf '%s\n' "$2" >>"$work/site/$1"
}

clean_site
passes "a sound site is accepted"

clean_site && add css/base.css "h2 { background: url(\"data:image/svg+xml;utf8,<rect filter='url(%23n)'/>\") }"
passes "an address inside an embedded picture is not read as a file"

clean_site && add index.html '<a href="#">x</a>'
rejects "a link to # is rejected" 'index.html: empty link'
clean_site && add index.html '<a href="">x</a>'
rejects "an empty link is rejected" 'index.html: empty link'
clean_site && add index.html '<a href="#nowhere">x</a>'
rejects "a link to a missing id is rejected" '#nowhere'
clean_site && add index.html '<img src="assets/gone.png" alt="">'
rejects "a missing picture is rejected" 'assets/gone.png'
clean_site && add index.html '<link rel="stylesheet" href="css/gone.css">'
rejects "a missing stylesheet is rejected" 'css/gone.css'
clean_site && add index.html '<img src="/assets/shot.png" alt="">'
rejects "a path from the server root is rejected" '/assets/shot.png'
clean_site && add css/base.css 'h1 { background: url("../assets/gone.svg") }'
rejects "a missing file in a stylesheet is rejected" 'css/base.css: missing file ../assets/gone.svg'
clean_site && add js/main.js "import './gone.js'"
rejects "a missing script import is rejected" 'js/main.js: missing file ./gone.js'
clean_site && add index.html "<a href=\"$releases/Other.dmg\">x</a>"
rejects "a download the release does not carry is rejected" 'Other.dmg'
clean_site && rm "$work/site/assets/share-card.png"
rejects "a missing share card is rejected" 'assets/share-card.png'
clean_site && png "$work/site/assets/share-card.png" 600 315
rejects "a share card of the wrong size is rejected" '1200x630'

clean_site && add index.html '<a href="help/">x</a><a href="help/#private">y</a><a href="help/?q=1">z</a>'
passes "a link to another page and to an id on it is accepted"
clean_site && add index.html '<a href="help/#gone">x</a>'
rejects "a link to a missing id on another page is rejected" 'help/#gone'
clean_site && add index.html '<a href="gone/">x</a>'
rejects "a link to a missing page is rejected" 'gone/'
clean_site && add index.html '<a href="empty/">x</a>'
rejects "a link to a folder without a page is rejected" 'empty/'
clean_site && add help/index.html '<a href="../#gone">x</a>'
rejects "a bad link on another page is rejected" 'help/index.html:'
clean_site && add index.html '<a href="/MediaGrabber/help/#private">x</a>'
passes "a path under the published folder is accepted"
clean_site && add index.html '<a href="/MediaGrabber/gone/">x</a>'
rejects "a missing page under the published folder is rejected" '/MediaGrabber/gone/'
clean_site && add index.html '<a href="/help/">x</a>'
rejects "a page path from the server root is rejected" '/help/'

clean_site && add index.html '<div class="shot">Screenshot</div>'
passes "an unfinished picture is allowed while the page is being built"
run_checker --publishing
if [ "$status" = 1 ] && grep -qF 'placeholder picture' "$work/output"; then
    report ok "an unfinished picture stops publishing"
else
    report no "an unfinished picture stops publishing"
fi

status=0
{ "$py" "$repo/scripts/site-build.py" "$work/built" && "$py" "$checker" "$work/built"; } >"$work/output" 2>&1 || status=$?
if [ "$status" = 0 ]; then report ok "the committed pages pass"; else report no "the committed pages pass"; fi

if [ "$fails" -ne 0 ]; then
    printf '\n%d test(s) failed\n' "$fails"
    exit 1
fi
printf '\nall tests passed\n'
