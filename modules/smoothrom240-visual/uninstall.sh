#!/system/bin/sh
# KernelSU uninstall hook for SmoothROM v2.4.1 — iOS Visual Assets
# User-visible files in /sdcard/Pictures/SmoothROM are intentionally kept.
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v241_visual.log}"
srom_log "uninstall requested - wallpapers in Pictures/SmoothROM are kept"
srom_log "uninstall complete"
