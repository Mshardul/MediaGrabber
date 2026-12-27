#!/usr/bin/env bash
# Fails when the pinned downloader is behind, so a bump does not wait for a user to hit a broken site.

set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
lock="${MG_TOOLS_LOCK:-$root/scripts/tools.lock}"

pinned="$(awk '$1 == "yt-dlp" { print $2 }' "$lock")"
[ -n "$pinned" ] || {
    echo "no yt-dlp line in $lock" >&2
    exit 2
}

# The redirect of the latest-release page names the tag, without the API's request limit.
latest_url="$(curl -fsSIL --retry 2 -o /dev/null -w '%{url_effective}' \
    https://github.com/yt-dlp/yt-dlp/releases/latest)" || {
    echo "could not ask GitHub for the latest yt-dlp release" >&2
    exit 2
}
case "$latest_url" in
*/releases/tag/*) latest="${latest_url##*/}" ;;
*)
    echo "unexpected address for the latest release: $latest_url" >&2
    exit 2
    ;;
esac

if [ "$pinned" != "$latest" ]; then
    echo "yt-dlp is pinned at $pinned but the latest release is $latest" >&2
    exit 1
fi
echo "yt-dlp $pinned is the latest release"
