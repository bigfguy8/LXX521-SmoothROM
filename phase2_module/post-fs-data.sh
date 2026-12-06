#!/system/bin/sh
# SmoothROM Phase 2 RRO post-fs-data
# Sets correct permissions and SELinux context for the RRO APK

set -u

MODDIR=${0%/*}
APK_DIR="$MODDIR/system/product/overlay/SmoothROM_Phase2_RRO"
APK_FILE="$APK_DIR/phase2-rro.apk"

# Ensure directory permissions
chmod 0755 "$APK_DIR"

# Ensure APK permissions
chmod 0644 "$APK_FILE"

# Set SELinux context (system_file for product overlay)
chcon u:object_r:system_file:s0 "$APK_FILE" 2>/dev/null || true
chcon u:object_r:system_file:s0 "$APK_DIR" 2>/dev/null || true

# Verify APK is readable
if [ ! -r "$APK_FILE" ]; then
    echo "ERROR: Phase 2 RRO APK not readable" >&2
    exit 1
fi

exit 0
