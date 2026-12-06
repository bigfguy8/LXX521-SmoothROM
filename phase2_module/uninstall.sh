#!/system/bin/sh
# SmoothROM Phase 2 RRO uninstall hook
# Cleanly removes the RRO overlay

set -u

MODDIR=${0%/*}
APK_DIR="$MODDIR/system/product/overlay/SmoothROM_Phase2_RRO"

echo "- SmoothROM Phase 2 RRO: uninstall requested"

# The APK is in system/product/overlay which KernelSU manages
# Just ensure clean removal
if [ -d "$APK_DIR" ]; then
    rm -rf "$APK_DIR"
    echo "- Removed $APK_DIR"
fi

echo "- Phase 2 RRO uninstalled. Reboot to restore stock shapes."
exit 0
