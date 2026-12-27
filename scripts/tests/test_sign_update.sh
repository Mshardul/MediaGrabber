#!/usr/bin/env bash
# Tests for sign-update.sh — run: scripts/tests/test_sign_update.sh
set -euo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/release/sign-update.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work" 2>/dev/null || true' EXIT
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

# A derived-data folder holding only this build's pinned Sparkle artifact, like the release build.
repo="$(cd "$(dirname "$0")/../.." && pwd)"
pinned="$(sed -n 's/.*sparkle-project\/Sparkle", exact: "\([^"]*\)".*/\1/p' "$repo/Project.swift")"
home="$work/home"
derived="$work/derived"
tool_dir="$derived/SourcePackages/artifacts/sparkle/Sparkle/bin"
mkdir -p "$tool_dir" "$work/bin" "$work/run" "$work/assets"
printf '#!/bin/sh\necho '"'"'sparkle:edSignature="SIG123" length="12"'"'"'\n' >"$tool_dir/sign_update"
chmod +x "$tool_dir/sign_update"
write_state() {
    printf '{"source":{"url":"https://github.com/sparkle-project/Sparkle/releases/download/%s/Sparkle-for-Swift-Package-Manager.zip"}}\n' "$1" \
        >"$derived/SourcePackages/workspace-state.json"
}
write_state "$pinned"
# Decoys the script must ignore: another project's DerivedData and a copy in the working directory.
decoy_dir="$home/Library/Developer/Xcode/DerivedData/OtherApp/SourcePackages/artifacts/sparkle/Sparkle/bin"
mkdir -p "$decoy_dir" "$work/run/Sparkle/bin"
printf '#!/bin/sh\necho '"'"'sparkle:edSignature="DECOY" length="12"'"'"'\n' >"$decoy_dir/sign_update"
cp "$decoy_dir/sign_update" "$work/run/Sparkle/bin/sign_update"
chmod +x "$decoy_dir/sign_update" "$work/run/Sparkle/bin/sign_update"
printf 'disk image\n' >"$work/run/MediaGrabber-0.1.0.dmg"
: >"$work/github-output"

# Stub gh that simulates "release not found"
cat >"$work/bin/gh" <<'STUB'
#!/usr/bin/env bash
case "$1 $2" in
  "release view")
    echo "release not found" >&2
    exit 1
    ;;
  *)
    exit 0
    ;;
esac
STUB
chmod +x "$work/bin/gh"

run_sign() {
    (cd "$work/run" && HOME="$home" MG_DERIVED_DATA="$derived" PATH="$work/bin:$PATH" GITHUB_OUTPUT="$work/github-output" \
        GH_TOKEN=test GITHUB_REPOSITORY=owner/repo \
        SPARKLE_EDDSA_PRIVATE_KEY=key bash "$script" MediaGrabber-0.1.0.dmg 0.1.0 "$work/assets")
}

check "signing succeeds when no earlier release exists" run_sign
check "the appcast carries the signature" grep -q 'SIG123' "$work/assets/appcast.xml"
check "a sign_update found elsewhere is ignored" bash -c "! grep -q DECOY $work/assets/appcast.xml"
check "the signed output is written for the workflow" grep -qx 'signed=true' "$work/github-output"

# Test: an earlier release exists (its feed must be downloaded and kept)
cat >"$work/bin/gh" <<'STUB'
#!/usr/bin/env bash
case "$1 $2" in
  "release view") echo '{"tagName":"v0.0.9"}' ;;
  "release download")
    while [ $# -gt 0 ]; do
      [ "$1" = "--output" ] && out="$2"
      shift
    done
    printf '<item><sparkle:version>0.0.9</sparkle:version><enclosure url="u" sparkle:edSignature="OLD" length="1"/></item>\n' > "$out"
    ;;
esac
STUB
chmod +x "$work/bin/gh"

check "signing succeeds when an earlier release exists" run_sign
check "the earlier item stays in the appcast" grep -q 'OLD' "$work/assets/appcast.xml"
check "the new item joins the appcast" grep -q 'SIG123' "$work/assets/appcast.xml"

# Test: gh returns an authentication error (should fail)
cat >"$work/bin/gh" <<'STUB'
#!/usr/bin/env bash
case "$1 $2" in
  "release view")
    echo "authentication failed" >&2
    exit 1
    ;;
  *)
    exit 0
    ;;
esac
STUB
chmod +x "$work/bin/gh"

msg="$(cd "$work/run" && HOME="$home" MG_DERIVED_DATA="$derived" PATH="$work/bin:$PATH" GITHUB_OUTPUT="$work/github-output" \
    GH_TOKEN=test GITHUB_REPOSITORY=owner/repo \
    SPARKLE_EDDSA_PRIVATE_KEY=key bash "$script" MediaGrabber-0.1.0.dmg 0.1.0 "$work/assets" 2>&1 || true)"
check "authentication error fails the script" bash -c "grep -q 'failed to look up the latest release' <<<\"$msg\""

# Test: the pinned sign_update is missing, so a copy elsewhere must not be used.
mv "$tool_dir/sign_update" "$tool_dir/sign_update.bak"
msg="$(cd "$work/run" && HOME="$home" MG_DERIVED_DATA="$derived" PATH="$work/bin:$PATH" GH_TOKEN=test GITHUB_REPOSITORY=owner/repo \
    SPARKLE_EDDSA_PRIVATE_KEY=key bash "$script" MediaGrabber-0.1.0.dmg 0.1.0 "$work/assets" 2>&1 || true)"
check "a missing pinned sign_update fails the script" bash -c "grep -q 'the pinned Sparkle sign_update was not found' <<<\"$msg\""
mv "$tool_dir/sign_update.bak" "$tool_dir/sign_update"

# Test: the build resolved a different Sparkle version than Project.swift pins.
write_state "0.0.0"
msg="$(cd "$work/run" && HOME="$home" MG_DERIVED_DATA="$derived" PATH="$work/bin:$PATH" GH_TOKEN=test GITHUB_REPOSITORY=owner/repo \
    SPARKLE_EDDSA_PRIVATE_KEY=key bash "$script" MediaGrabber-0.1.0.dmg 0.1.0 "$work/assets" 2>&1 || true)"
check "an unpinned Sparkle build fails the script" bash -c "grep -q 'the pinned Sparkle sign_update was not found' <<<\"$msg\""
write_state "$pinned"

if [ "$fails" -ne 0 ]; then
    printf '\n%d test(s) failed\n' "$fails"
    exit 1
fi
printf '\nall tests passed\n'
