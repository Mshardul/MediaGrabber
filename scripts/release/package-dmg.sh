#!/usr/bin/env bash
# Puts the disk image, the pinned source files and SHA256SUMS into one assets folder.
set -euo pipefail

app="$(cd "${1:?app bundle}" && pwd)"
version="${2:?version}"
assets="${3:?assets directory}"
root="$(cd "$(dirname "$0")/../.." && pwd)"

mkdir -p "$assets"
assets="$(cd "$assets" && pwd)"
dmg="$assets/MediaGrabber-$version.dmg"
staging="$(mktemp -d)"
trap 'rm -rf "$staging"' EXIT
cp -R "$app" "$staging/"
rm -f "$dmg"
"$root/scripts/create-dmg" --volname "MediaGrabber $version" \
    --window-size 600 400 --icon-size 128 \
    --icon "$(basename "$app")" 150 180 --app-drop-link 450 180 \
    "$dmg" "$staging"
[ -f "$dmg" ] || {
    echo "dmg not created" >&2
    exit 1
}
# The product page links to a name that stays the same across versions.
cp "$dmg" "$assets/MediaGrabber.dmg"

MG_TOOLS_LOCK="${MG_TOOLS_LOCK:-$root/scripts/tools.lock}" \
    "$root/scripts/release-assets.sh" sources "$assets"

(
    cd "$assets"
    find . -maxdepth 1 -type f ! -name SHA256SUMS | sed 's|^\./||' | LC_ALL=C sort |
        while IFS= read -r file; do
            shasum -a 256 "$file"
        done >"$staging/SHA256SUMS"
    mv "$staging/SHA256SUMS" SHA256SUMS
    shasum -a 256 -c SHA256SUMS
)
