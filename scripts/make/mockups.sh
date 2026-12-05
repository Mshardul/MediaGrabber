#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
port="${PORT:-8790}"
url="http://127.0.0.1:$port/docs/mockups/screens.html"

cd "$root/docs/mockups"
"$root/.venv/bin/python" build.py >/dev/null

if ! curl -s -o /dev/null "http://127.0.0.1:$port/"; then
    cd "$root"
    nohup "$root/.venv/bin/python" -m http.server "$port" --bind 127.0.0.1 >/dev/null 2>&1 &
    until curl -s -o /dev/null "http://127.0.0.1:$port/"; do sleep 0.2; done
fi

open "$url"
echo "Mockups at $url (stop with: pkill -f 'http.server $port')"
