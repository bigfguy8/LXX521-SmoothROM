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

sed -i "1s|.*|# SmoothROM 2.2.0 — LXX521 ($TAG)|" "$REPO_DIR/README.md"
sed -i "1s|.*|# SmoothROM 2.2.0 ($TAG) — Release Notes|" "$REPO_DIR/RELEASE_NOTES.md"

set_line "$REPO_DIR/README.md" '> **Download:**' \
    "> **Download:** $URL — active release for $TAG (see SHA256SUMS.txt)."
set_line "$REPO_DIR/RELEASE_NOTES.md" '**Release:**' "**Release:** $URL"
set_line "$SCRIPT_DIR/module.prop" 'release=' "release=$URL"

echo "Synced About/release metadata to $TAG ($URL)"
