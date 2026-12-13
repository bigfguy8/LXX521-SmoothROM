#!/usr/bin/env sh
# shellcheck shell=sh disable=SC2044
# PATCH B: Insert into .github/workflows/main.yml "Inject TEE Files" step
# AFTER the chmod 755 lines, BEFORE the TEE_ACTIVATION block.
#
# Assigns stock-equivalent SELinux contexts to injected TEE binaries/libraries.
# On TWRP recovery (permissive via androidboot.selinux=permissive) this is
# belt-and-suspenders, but required if ever built enforcing.

set -e

# ---- PATCH B: SELinux contexts on injected TEE files ----
for f in \
  "$RAMDISK/vendor/bin/teed" \
  "$RAMDISK/vendor/bin/tee_check_keybox" \
  "$RAMDISK/vendor/bin/hw/android.hardware.security.keymint@3.0-service.trustkernel" \
  "$RAMDISK/vendor/bin/hw/android.hardware.gatekeeper-service.trustkernel"; do
  [ -f "$f" ] && chcon u:object_r:vendor_file:s0 "$f" 2>/dev/null || true
done

for f in "$RAMDISK"/vendor/lib64/*.so; do
  [ -f "$f" ] && chcon u:object_r:vendor_file:s0 "$f" 2>/dev/null || true
done

# T6 app + data keep vendor_app contexts
find "$RAMDISK/vendor/app/t6" -type f -exec chcon u:object_r:vendor_file:s0 {} \; 2>/dev/null || true
find "$RAMDISK/vendor/app/t6" -type d -exec chcon u:object_r:vendor_file:s0 {} \; 2>/dev/null || true

echo "PATCH B applied: SELinux contexts set on TEE files"