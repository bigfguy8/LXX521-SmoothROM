#!/bin/sh
# shellcheck shell=sh
# Idempotent About / release metadata sync for LXX521-SmoothROM.
# Writes the ACTIVE release tag and URL into README.md, RELEASE_NOTES.md and
# scripts/module.prop. Never creates, moves or reuses a git tag / GitHub release.
#
# Tag source (first non-empty wins):
#   SMOOTHROM_RELEASE_TAG  - explicit, used by CI from github.ref_name
#   GITHUB_REF             - refs/tags/<tag>
#   scripts/module.prop    - existing release= URL (keeps local runs idempotent)

set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
REPO_DIR=$(dirname "$SCRIPT_DIR")
RETIRED="$SCRIPT_DIR/retired_tags.txt"
REPO_URL=https://github.com/bigfguy8/LXX521-SmoothROM

# Never leave *.sr_tmp files behind if interrupted.
cleanup_tmp() {
    find "$REPO_DIR" -maxdepth 1 -name '*.sr_tmp' -delete 2>/dev/null || true
}
trap cleanup_tmp EXIT INT TERM

TAG=${SMOOTHROM_RELEASE_TAG:-}
if [ -z "$TAG" ] && [ -n "${GITHUB_REF:-}" ]; then
    case "$GITHUB_REF" in
        refs/tags/*) TAG=${GITHUB_REF#refs/tags/} ;;
    esac
fi
if [ -z "$TAG" ]; then
    TAG=$(sed -n 's#^release='"$REPO_URL"'/releases/tag/##p' \
        "$SCRIPT_DIR/module.prop" 2>/dev/null | head -n 1 || echo "")
fi

case "$TAG" in
    v*) ;;
    *) echo "sync_about.sh: no valid tag (need v*, got '${TAG}')" >&2; exit 1 ;;
esac

# Refuse tags already used by immutable past releases.
if [ -f "$RETIRED" ] && grep -Fxq "$TAG" "$RETIRED"; then
    echo "sync_about.sh: '$TAG' is an immutable/retired release - choose a new tag" >&2
    exit 1
fi

URL="$REPO_URL/releases/tag/$TAG"

# Replace every stale release URL with the active one.
rewrite_urls() {
    _f=$1
    [ -f "$_f" ] || return 0
    sed 's#'"$REPO_URL"'/releases/tag/v[A-Za-z0-9._-]*#'"$URL"'#g' "$_f" > "$_f.sr_tmp"
    mv "$_f.sr_tmp" "$_f"
}

# Replace (or append) a canonical line identified by a literal prefix.
set_line() {
    _f=$1
    _prefix=$2
    _line=$3
    [ -f "$_f" ] || return 0
    awk -v p="$_prefix" -v l="$_line" '
        index($0, p) == 1 { print l; seen = 1; next }
        { print }
        END { if (!seen) print l }
    ' "$_f" > "$_f.sr_tmp"
    mv "$_f.sr_tmp" "$_f"
}

rewrite_urls "$REPO_DIR/README.md"
rewrite_urls "$REPO_DIR/RELEASE_NOTES.md"
rewrite_urls "$SCRIPT_DIR/module.prop"
rewrite_urls "$REPO_DIR/ios-glass-overlay/module.prop"
rewrite_urls "$REPO_DIR/systemui-liquid-glass/module.prop"

VERSION=$(cat "$REPO_DIR/VERSION" 2>/dev/null || echo 'unknown')
sed -i "1s|.*|# SmoothROM $VERSION — LXX521 ($TAG)|" "$REPO_DIR/README.md"
sed -i "1s|.*|# SmoothROM $VERSION ($TAG) — Release Notes|" "$REPO_DIR/RELEASE_NOTES.md"
VC=$(printf '%s\n' "$VERSION" | awk -F. '{print $1*1000 + $2*100 + $3*10}')
set_line "$REPO_DIR/README.md" '> ⚠️ Use ' \
    "> ⚠️ Use **$VERSION**. The original v2.1 ZIP is broken (no root service.sh). Module version \`$VERSION\`, versionCode=$VC."

set_line "$REPO_DIR/README.md" '> **Download:**' \
    "> **Download:** $URL — active release for $TAG (see SHA256SUMS.txt)."
set_line "$REPO_DIR/RELEASE_NOTES.md" '**Release:**' "**Release:** $URL"
set_line "$REPO_DIR/README.md" '| `LXX521_Glass_Bundle_v' \
    "| \`LXX521_Glass_Bundle_v${VERSION}_ksu.zip\` | **Recommended** — merged single module (\`smoothrom-glass-bundle\`), all 13 overlays, one source of truth |"
set_line "$REPO_DIR/RELEASE_NOTES.md" '| `LXX521_Glass_Bundle_v' \
    "| \`LXX521_Glass_Bundle_v${VERSION}_ksu.zip\` | Recommended merged module (\`smoothrom-glass-bundle\`) — all 13 overlays in one ZIP |"
set_line "$SCRIPT_DIR/module.prop" 'release=' "release=$URL"
# All module artifacts share the same version/versionCode as the main module.
set_line "$SCRIPT_DIR/module.prop" 'version=' "version=v$VERSION"
set_line "$SCRIPT_DIR/module.prop" 'versionCode=' "versionCode=$VC"
set_line "$REPO_DIR/ios-glass-overlay/module.prop" 'version=' "version=v$VERSION"
set_line "$REPO_DIR/ios-glass-overlay/module.prop" 'versionCode=' "versionCode=$VC"
set_line "$REPO_DIR/systemui-liquid-glass/module.prop" 'version=' "version=v$VERSION"
set_line "$REPO_DIR/systemui-liquid-glass/module.prop" 'versionCode=' "versionCode=$VC"
if [ -f "$REPO_DIR/glass-bundle/module.prop" ]; then
    set_line "$REPO_DIR/glass-bundle/module.prop" 'version=' "version=v$VERSION"
    set_line "$REPO_DIR/glass-bundle/module.prop" 'versionCode=' "versionCode=$VC"
    set_line "$REPO_DIR/glass-bundle/module.prop" 'release=' "release=$URL"
fi

# GitHub About / repository description. Always derive it from the active tag
# and VERSION file so it can never go stale. Remote update is enabled by CI
# via SMOOTHROM_SYNC_GH_DESCRIPTION=1; local runs stay harmless.
DESC="SmoothROM $VERSION ($TAG) for Lava Play Ultra 5G (LXX521 / MT6878, Android 15 & Android 16+, KernelSU-Next): systemless runtime/kernel tuning, idempotent SystemUI liquid glass overlays, TrustKernel FBE decryption support."

# Module metadata descriptions are derived from the same source of truth.
set_line "$SCRIPT_DIR/module.prop" 'description=' \
    "description=SmoothROM $VERSION ($TAG): systemless runtime/kernel tuning for LXX521 MT6878, Android 15 & 16+, KernelSU-Next. Battery/thermal/RAM/IO/network, idempotent SystemUI liquid glass overlays. No /system writes (EROFS safe)."
set_line "$REPO_DIR/ios-glass-overlay/module.prop" 'description=' \
    "description=SmoothROM $VERSION ($TAG): systemless iOS-style glass overlays via cmd overlay fabricate - SystemUI colors, no /system writes, reversible. LXX521 MT6878 Android 15 & 16+."
set_line "$REPO_DIR/systemui-liquid-glass/module.prop" 'description=' \
    "description=SmoothROM $VERSION ($TAG): safe SystemUI-only liquid glass colors via cmd overlay fabricate. No /system writes, no smali, fully reversible. Android 15 & 16+."

if [ -f "$REPO_DIR/REPO_METADATA.txt" ]; then
    set_line "$REPO_DIR/REPO_METADATA.txt" 'SmoothROM ' "$DESC"
    set_line "$REPO_DIR/REPO_METADATA.txt" '  --description "SmoothROM' \
        "  --description \"$DESC\" \\"
fi

if [ "${SMOOTHROM_SYNC_GH_DESCRIPTION:-0}" = "1" ] && command -v gh >/dev/null 2>&1; then
    gh repo edit bigfguy8/LXX521-SmoothROM --description "$DESC" >/dev/null 2>&1 \
        || echo "sync_about.sh: WARN - could not update remote description" >&2
fi

echo "Synced About/release metadata + descriptions to $TAG ($URL)"
