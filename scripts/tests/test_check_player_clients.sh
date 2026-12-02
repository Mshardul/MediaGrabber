#!/usr/bin/env bash
# Tests for check-player-clients.sh — run: scripts/tests/test_check_player_clients.sh
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
script="$root/release/check-player-clients.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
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

fails_with() {
    local expected="$1"
    shift
    local output
    if output="$("$@" 2>&1)"; then
        return 1
    fi
    printf '%s' "$output" | grep -q "$expected"
}

printf 'yt-dlp 2026.11.23 https://example.invalid/yt-dlp abc\n' >"$work/tools.lock"
cat >"$work/_base.py" <<'PY'
INNERTUBE_CONTEXT = {
    'web_not_a_client': {
    },
}

INNERTUBE_CLIENTS = {
    'web': {
        'INNERTUBE_CONTEXT': {},
    },
    'tv_simply': {
    },
    'web_embedded': {
    },
    '_hidden': {
    },
}

OTHER = {
    'ios': {
    },
}
PY

run() {
    MG_TOOLS_LOCK="$work/tools.lock" MG_YTDLP_CLIENT_SOURCE="$work/_base.py" MG_PLAYER_CLIENTS="$work/clients.json" "$script"
}

printf '{"playerClients": ["default", "tv_simply", "web_embedded"]}\n' >"$work/clients.json"
check "a list of real clients passes" run

printf '{"playerClients": ["tv_simply", "tv_embedded"]}\n' >"$work/clients.json"
check "an unknown client fails and is named" fails_with "tv_embedded" run

printf '{"playerClients": ["_hidden"]}\n' >"$work/clients.json"
check "a client yt-dlp does not let users request fails" fails_with "_hidden" run

printf '{"playerClients": ["ios"]}\n' >"$work/clients.json"
check "a name from another table in the file fails" fails_with "ios" run

printf '{"playerClients": []}\n' >"$work/clients.json"
check "an empty list fails" fails_with "no player clients" run

printf '{"playerClients": ["default"]}\n' >"$work/clients.json"
printf 'nothing useful\n' >"$work/_base.py"
check "an unreadable client table fails instead of passing" fails_with "could not read" run

: >"$work/tools.lock"
check "a missing yt-dlp pin fails" fails_with "no yt-dlp pin" run

[ "$fails" -eq 0 ]
