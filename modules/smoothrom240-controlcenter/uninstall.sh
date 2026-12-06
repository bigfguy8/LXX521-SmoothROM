#!/system/bin/sh
# KernelSU uninstall hook for SmoothROM v2.4.1 — SmoothROM iOS Control Center v2.4.1
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v241_controlcenter.log}"
srom_log "uninstall requested"
srom_disable_prefix "srom240_cc"
am force-stop com.android.systemui 2>/dev/null || true
srom_log "uninstall complete"
