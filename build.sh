#!/usr/bin/env bash
# shellcheck shell=bash
# Build script for SmoothROM LXX521 KernelSU Module
# Reads version from VERSION file, creates module ZIP with proper naming

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Read version
VERSION=$(cat VERSION 2>/dev/null || echo "21")
DATE=$(date +%Y%m%d)

# Compute versionCode from VERSION (e.g., 2.1 -> 210 by stripping dots and multiplying by 10)
VERSION_CODE=$(( ${VERSION//./} * 10 ))

echo "Building SmoothROM v${VERSION} (${DATE})"

# Module directory structure
MODULE_DIR="out/smoothrom-v${VERSION}"
BIN_DIR="${MODULE_DIR}/system/bin"
MODULE_PROP="${MODULE_DIR}/module.prop"
VERSION_FILE="${MODULE_DIR}/VERSION"

# Clean and create directories
rm -rf "$MODULE_DIR"
mkdir -p "$BIN_DIR"

# Copy scripts to module bin (include extensionless scripts like
# 99-battery-optimize and shared helpers; skip only module.prop).
echo "Copying scripts..."
for script in scripts/*; do
    [ -f "$script" ] || continue
    [ "$(basename "$script")" = "module.prop" ] && continue
    cp "$script" "$BIN_DIR/"
done

# KernelSU executes <module>/service.sh at the module ROOT, not from system/bin.
# Place it there so the module actually starts its daemons on boot.
echo "Installing root service.sh..."
cp scripts/service.sh "${MODULE_DIR}/service.sh"
chmod 755 "${MODULE_DIR}/service.sh"

# Copy module.prop and update version
echo "Generating module.prop..."
sed "s/version=v.*/version=v${VERSION}/; s/versionCode=[0-9]*/versionCode=${VERSION_CODE}/" scripts/module.prop > "$MODULE_PROP"

# Copy VERSION file
cp VERSION "$VERSION_FILE"

# Create module ZIP
ZIP_NAME="LXX521_SmoothROM_${DATE}_v${VERSION}_full_features_ksu_module.zip"
echo "Creating ${ZIP_NAME}..."
cd "$MODULE_DIR"
zip -r "../../${ZIP_NAME}" . -x "*.git*"
cd "$SCRIPT_DIR"

# Generate SHA256
echo "Generating checksum..."
HASH=$(sha256sum "${ZIP_NAME}" | awk '{print $1}')
echo "${HASH}  ${ZIP_NAME}" > "${ZIP_NAME}.sha256"
cat "${ZIP_NAME}.sha256"

# Update main SHA256SUMS.txt (replace if exists, otherwise append)
# Use awk to handle the replacement properly
awk -v hash="${HASH}" -v zip="${ZIP_NAME}" '
    $2 == zip { $1 = hash; found = 1 }
    { print }
    END { if (!found) print hash "  " zip }
' SHA256SUMS.txt > SHA256SUMS.txt.tmp && mv SHA256SUMS.txt.tmp SHA256SUMS.txt

echo "Build complete: ${ZIP_NAME}"
echo "Checksum: ${HASH}  ${ZIP_NAME}"