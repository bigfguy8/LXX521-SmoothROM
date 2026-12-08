#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# SmoothROM v3.0.0 — ALL-IN-ONE (Fresh Start)
# Systemless: runtime RRO colours, shared-storage media, opt-in gestures.
# No /system, /vendor or /product writes and no remounts.
set -u
MODDIR=${0%/*}
# KernelSU may exec this script before system_server serves `cmd overlay`;
# srom_wait_boot (below) delays srom_init until boot completes, and srom_init
# additionally retries while the overlay service comes up.
export SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v300_allinone.log}"
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
srom_wait_boot 6
srom_init allinone || exit 0

# 1. Adopt settings backups orphaned by an interrupted v2.4.x-v2.9.x
#    migration before the palette pack captures new originals.
srom_adopt_legacy_backups

# 2. All 17 overlay packs (framework palette + SystemUI).
srom_pack_all

# 3. Original wallpapers and tones -> shared storage (additive, never deletes).
srom_sync_dir "$MODDIR/system/media/wallpapers"      "$SROM_SDCARD"/Pictures/SmoothROM/Wallpapers
srom_sync_dir "$MODDIR/assets/sounds/ringtones"      "$SROM_SDCARD"/Ringtones
srom_sync_dir "$MODDIR/assets/sounds/notifications" "$SROM_SDCARD"/Notifications
srom_sync_dir "$MODDIR/assets/sounds/alarms"        "$SROM_SDCARD"/Alarms
srom_scan_media "$SROM_SDCARD"/Pictures/SmoothROM/Wallpapers/*.jpg \
    "$SROM_SDCARD"/Ringtones/*.ogg "$SROM_SDCARD"/Notifications/*.ogg "$SROM_SDCARD"/Alarms/*.ogg
[ -f "$MODDIR/system/media/bootanimation.zip" ] && \
    srom_log "boot animation staged (system/media/bootanimation.zip)"

# 5. Restart SystemUI only if an overlay actually changed.
srom_finish

# 6. Gestures stay opt-in: nothing happens unless the config enables it.
srom_gesture_config "$SROM_STATE_DIR/gestures.conf" srom300_gestures
srom_log "ALL-IN-ONE complete"
srom_unlock