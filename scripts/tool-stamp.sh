#!/usr/bin/env bash
# One stamp from every locked input, so a bump to any of them rebuilds the tool.
set -euo pipefail
printf '%s\n' "$@" | shasum -a 256 | cut -d' ' -f1
