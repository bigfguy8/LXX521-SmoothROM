#!/usr/bin/env bash
# Build script for SystemUI Liquid Glass module

set -euo pipefail

VERSION=$(cat VERSION 2>/dev/null || echo "unknown")
VERSION_CODE=$(( ${VERSION//./} * 10 ))
MODDIR="systemui-liquid-glass"
OUT_DIR="out/liquid-glass"
BIN_DIR="${OUT_DIR}/system/bin"
ZIP_NAME="LXX521_SystemUI_Liquid_Glass_v${VERSION}_ksu.zip"

rm -rf "${OUT_DIR}"
mkdir -p "${BIN_DIR}"

# Update module.prop with current version
sed "s/version=v.*/version=v${VERSION}/; s/versionCode=[0-9]*/versionCode=${VERSION_CODE}/" "${MODDIR}/module.prop" > "${OUT_DIR}/module.prop"

# Copy module files
cp "${MODDIR}/service.sh" "${OUT_DIR}/service.sh"
chmod 755 "${OUT_DIR}/service.sh"

# Copy helper scripts
for script in sdk_compat.sh tuning_compat.sh uninstall.sh; do
    cp "${MODDIR}/${script}" "${BIN_DIR}/"
done

# Create ZIP
cd "${OUT_DIR}"
zip -r "../../${ZIP_NAME}" . -x "*.git*"
cd ../..

# Generate checksum
sha256sum "${ZIP_NAME}" > "${ZIP_NAME}.sha256"
cat "${ZIP_NAME}.sha256"

echo "Build complete: ${ZIP_NAME}"