#!/system/bin/sh
# KernelSU Next adapter for SmoothROM v3.0.0 ALL-IN-ONE
# Verifies KernelSU Next module interface and ensures required directories exist.
# This adapter is sourced from customize.sh after root platform detection.
# It uses ui_print (defined in customize.sh) and does NOT duplicate
# srom_lib.sh shared functionality — it relies on the library being
# available later in service.sh/uninstall.sh.
#
# Only runs when SROM_ROOT_PLATFORM is explicitly kernelsu_next.
# Falls back gracefully when KSNext interface is unavailable (matches v3.0.1 behavior).

# Verify KSNext module interface
if [ ! -x "$MODPATH/../../ksud" ] && [ ! -x "${SROM_ADB_DIR:-/data/adb}/ksud" ]; then
    ui_print "! KSud not found — falling back to systemless install"
else
    ui_print "- KernelSU Next adapter: verifying module interface"
    # KSNext module interface check
    # The module must provide customize.sh, service.sh, uninstall.sh
    # and have a valid module.prop
    if [ -f "$MODPATH/module.prop" ]; then
        ui_print "- KernelSU Next: module.prop present"
    else
        ui_print "! KernelSU Next: module.prop missing"
    fi
    if [ -f "$MODPATH/service.sh" ]; then
        ui_print "- KernelSU Next: service.sh present"
    else
        ui_print "! KernelSU Next: service.sh missing"
    fi
    if [ -f "$MODPATH/uninstall.sh" ]; then
        ui_print "- KernelSU Next: uninstall.sh present"
    else
        ui_print "! KernelSU Next: uninstall.sh missing"
    fi
fi

# KSNext-specific: ensure lock directory exists (defaults mirror
# srom_lib.sh, which is not loaded yet at customize.sh time).
mkdir -p "${SROM_LOCK_DIR:-/data/local/tmp}" 2>/dev/null || true
# KSNext-specific: ensure resource cache directory exists
mkdir -p "${SROM_RESOURCE_CACHE:-/data/resource-cache}" 2>/dev/null || true
ui_print "- KernelSU Next adapter: interface verification complete"
