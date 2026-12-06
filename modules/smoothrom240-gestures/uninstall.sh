#!/system/bin/sh
# KernelSU uninstall hook for SmoothROM v2.4.0 — iOS Gestures (opt-in)
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v240_gestures.log}"
srom_log "uninstall requested - restoring backed-up secure settings"
srom_setting_restore_all srom240_gestures
srom_log "uninstall complete"
