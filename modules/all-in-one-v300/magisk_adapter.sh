#!/system/bin/sh
# Magisk adapter for SmoothROM ALL-IN-ONE
# Verifies Magisk module interface and ensures required directories exist.
# This adapter is sourced from customize.sh after root platform detection.
# It uses ui_print (defined in customize.sh) and does NOT duplicate
# srom_lib.sh shared functionality — it relies on the library being
# available later in service.sh/uninstall.sh.
#
# Only runs when SROM_ROOT_PLATFORM is explicitly magisk.

# Verify Magisk module interface
if [ ! -d "/magisk" ] 2>/dev/null && [ ! -d "/sbin/.magisk" ] 2>/dev/null && [ ! -f "/sbin/.magisk" ] 2>/dev/null && [ -z "${MAGISKTMP:-}" ] && [ ! -x "${SROM_ADB_DIR:-/data/adb}/magisk/magisk" ]; then
    ui_print "! Magisk not detected — falling back to systemless install"
else
    ui_print "- Magisk adapter: verifying module interface"
    # Magisk module interface check
    # The module must provide customize.sh, service.sh, uninstall.sh
    # and have a valid module.prop
    if [ -f "$MODPATH/module.prop" ]; then
        ui_print "- Magisk: module.prop present"
    else
        ui_print "! Magisk: module.prop missing"
    fi
    if [ -f "$MODPATH/service.sh" ]; then
        ui_print "- Magisk: service.sh present"
    else
        ui_print "! Magisk: service.sh missing"
    fi
    if [ -f "$MODPATH/uninstall.sh" ]; then
        ui_print "- Magisk: uninstall.sh present"
    else
        ui_print "! Magisk: uninstall.sh missing"
    fi
    ui_print "- Magisk adapter: interface verification complete"
fi

# NOTE: never create /magisk — a missing /magisk means this is not a Magisk
# environment (verified on physical LXX521: /magisk absent under KernelSU
# Next), and creating it would leave a stray directory on the rootfs.
# Magisk-specific: ensure the module state directory exists.
mkdir -p "${STATE_DIR:-${SROM_STATE_DIR:-/data/adb/smoothrom}}" 2>/dev/null || true
