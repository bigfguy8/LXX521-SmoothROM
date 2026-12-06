#!/system/bin/sh
# KernelSU uninstall hook for SmoothROM v2.5.0 — iOS Control Center
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v250_controlcenter.log}"
srom_log "uninstall requested"
srom_disable_prefix "srom250_cc"
srom_restart_sysui
srom_log "uninstall complete"
