#!/system/bin/sh
# KernelSU uninstall hook for SmoothROM v2.5.0 — iOS Sounds & Boot Animation
# Copied sounds in shared storage are intentionally kept.
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v250_soundanim.log}"
srom_log "uninstall requested - copied sounds are kept"
srom_log "uninstall complete"
