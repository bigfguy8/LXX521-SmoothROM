#!/usr/bin/env bash
# Build the merged all-glass KernelSU module (13 overlays, one module).
set -euo pipefail
cd "$(dirname "$0")"
VERSION=$(cat VERSION 2>/dev/null || echo "unknown")
VERSION_CODE=$(( ${VERSION//./} * 10 ))
MODDIR="glass-bundle"
OUT_DIR="out/glass-bundle"
ZIP_NAME="LXX521_Glass_Bundle_v${VERSION}_ksu.zip"
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"
# Update module.prop with current version
sed "s/version=v.*/version=v${VERSION}/; s/versionCode=[0-9]*/versionCode=${VERSION_CODE}/" "$MODDIR"/module.prop > "$OUT_DIR"/module.prop
cp "$MODDIR"/service.sh "$MODDIR"/sdk_compat.sh \
   "$MODDIR"/tuning_compat.sh "$MODDIR"/uninstall.sh "$MODDIR"/customize.sh "$OUT_DIR/"
chmod 755 "$OUT_DIR"/*.sh
(
  cd "$OUT_DIR"
  zip -q -r "../../${ZIP_NAME}" .
)
sha256sum "$ZIP_NAME" > "$ZIP_NAME.sha256"
echo "Build complete: $ZIP_NAME"
cat "$ZIP_NAME.sha256"
