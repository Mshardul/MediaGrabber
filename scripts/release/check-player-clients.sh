#!/usr/bin/env bash
# Fails when the shipped YouTube player-client list names a client the pinned yt-dlp does not have.
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
lock="${MG_TOOLS_LOCK:-$root/scripts/tools.lock}"
config="${MG_PLAYER_CLIENTS:-$root/config/player-clients.json}"

version="$(awk '$1 == "yt-dlp" { print $2 }' "$lock")"
[ -n "$version" ] || {
    echo "no yt-dlp pin in $lock" >&2
    exit 1
}

source_file="${MG_YTDLP_CLIENT_SOURCE:-}"
if [ -z "$source_file" ]; then
    source_file="$(mktemp)"
    trap 'rm -f "$source_file"' EXIT
    curl -fsSL --retry 3 -o "$source_file" \
        "https://raw.githubusercontent.com/yt-dlp/yt-dlp/$version/yt_dlp/extractor/youtube/_base.py"
fi

# Clients whose name starts with an underscore cannot be requested, so they are not listed.
supported="$(sed -n '/^INNERTUBE_CLIENTS = {/,/^}/p' "$source_file" |
    sed -n "s/^    '\([a-z0-9_]*\)': {.*/\1/p" | grep -v '^_' || true)"
[ -n "$supported" ] || {
    echo "could not read the client table of yt-dlp $version" >&2
    exit 1
}

listed="$(grep -o '"[a-z0-9_]*"' "$config" | tr -d '"' | grep -v '^playerClients$' || true)"
[ -n "$listed" ] || {
    echo "no player clients listed in $config" >&2
    exit 1
}

missing=()
for name in $listed; do
    [ "$name" = "default" ] && continue
    printf '%s\n' "$supported" | grep -qx "$name" || missing+=("$name")
done

if [ "${#missing[@]}" -gt 0 ]; then
    echo "yt-dlp $version has no player client named: ${missing[*]}" >&2
    exit 1
fi
echo "player clients ok for yt-dlp $version: $(echo "$listed" | tr '\n' ' ')"
