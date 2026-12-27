#!/usr/bin/env bash
# Keeps an unfinished product page from going public ahead of a release.
set -euo pipefail

repo="$(cd "$(dirname "$0")/../.." && pwd)"
pages="$repo/.github/workflows/pages.yml"
release="$repo/.github/workflows/release.yml"
command_text='gh workflow run pages.yml --ref main'
fails=0

check() {
    local name="$1"
    shift
    if "$@" >/dev/null 2>&1; then
        printf 'ok   - %s\n' "$name"
    else
        printf 'FAIL - %s\n' "$name"
        fails=$((fails + 1))
    fi
}

no_push_trigger() {
    ! grep -q '^ *push:' "$pages"
}

step_containing() {
    awk -v want="$1" '
        /^      - / { if (index(block, want)) printf "%s", block; block = "" }
        { block = block $0 "\n" }
        END { if (index(block, want)) printf "%s", block }
    ' "$release"
}

condition_of() {
    step_containing "$1" | sed -n 's/^ *if: //p'
}

line_of() {
    awk -v want="$1" 'index($0, want) { print NR; exit }' "$release"
}

published_after_release() {
    local publish page
    publish="$(line_of 'scripts/release/publish-release.sh')"
    page="$(line_of "$command_text")"
    [ -n "$publish" ] && [ -n "$page" ] && [ "$page" -gt "$publish" ]
}

same_condition() {
    local wanted
    wanted="$(condition_of 'name: Publish release')"
    [ -n "$wanted" ] && [ "$(condition_of "$command_text")" = "$wanted" ]
}

checked_before_upload() {
    local built checked uploaded
    built="$(awk 'index($0, "scripts/site-build.py") { print NR; exit }' "$pages")"
    checked="$(awk 'index($0, "site-check.py --publishing build/site") { print NR; exit }' "$pages")"
    uploaded="$(awk 'index($0, "actions/upload-pages-artifact") { print NR; exit }' "$pages")"
    [ -n "$built" ] && [ -n "$checked" ] && [ -n "$uploaded" ] &&
        [ "$built" -lt "$checked" ] && [ "$checked" -lt "$uploaded" ] &&
        grep -q '^ *path: build/site$' "$pages"
}

check "an unfinished page is stopped before it is uploaded" checked_before_upload
check "the page workflow can be started by hand or by the release" grep -q '^ *workflow_dispatch:' "$pages"
check "a push does not publish the page" no_push_trigger
check "the page is published after the release" published_after_release
check "the release job may start a workflow" grep -q '^ *actions: write$' "$release"
check "a dry run does not publish the page" same_condition

if [ "$fails" -ne 0 ]; then
    printf '\n%d test(s) failed\n' "$fails"
    exit 1
fi
printf '\nall tests passed\n'
