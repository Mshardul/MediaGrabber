#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

printf 'yt-dlp 2026.01.01 https://example.invalid/yt-dlp abc\n' >"$work/tools.lock"
cat >"$work/curl" <<'STUB'
#!/usr/bin/env bash
[ -n "${STUB_URL:-}" ] || exit 22
printf '%s' "$STUB_URL"
STUB
chmod +x "$work/curl"

expect() {
    local wanted="$1" url="$2" status=0
    STUB_URL="$url" MG_TOOLS_LOCK="$work/tools.lock" PATH="$work:$PATH" \
        bash "$root/scripts/check-yt-dlp-pin.sh" >"$work/out" 2>&1 || status=$?
    [ "$status" -eq "$wanted" ] || {
        echo "expected exit $wanted, got $status for '$url':" >&2
        cat "$work/out" >&2
        exit 1
    }
}

tags=https://github.com/yt-dlp/yt-dlp/releases/tag
expect 0 "$tags/2026.01.01"
expect 1 "$tags/2026.02.02"
expect 2 "https://github.com/login"
expect 2 ""
