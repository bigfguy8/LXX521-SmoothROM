#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# SmoothROM v2.5.0 — ALL-IN-ONE (Liquid Glass)
# Systemless: runtime RRO colours, shared-storage media, opt-in gestures.
# No /system, /vendor or /product writes and no remounts.
set -u
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v250_allinone.log}"
srom_init allinone || exit 0
srom_wait_boot 6

# 1. All colour packs (identical overlay names to the individual modules, so
#    installing both never creates duplicate overlays).
srom_style_load
srom_pack_all

# 2. Original wallpapers and tones -> shared storage (additive, never deletes).
srom_sync_dir "$MODDIR/system/media/wallpapers"      "$SROM_SDCARD"/Pictures/SmoothROM/Wallpapers
srom_sync_dir "$MODDIR/assets/sounds/ringtones"      "$SROM_SDCARD"/Ringtones
srom_sync_dir "$MODDIR/assets/sounds/notifications" "$SROM_SDCARD"/Notifications
srom_sync_dir "$MODDIR/assets/sounds/alarms"        "$SROM_SDCARD"/Alarms
srom_scan_media "$SROM_SDCARD"/Ringtones/*.ogg "$SROM_SDCARD"/Notifications/*.ogg "$SROM_SDCARD"/Alarms/*.ogg
[ -f "$MODDIR/system/media/bootanimation.zip" ] && \
    srom_log "boot animation staged (system/media/bootanimation.zip)"

# 3. Restart SystemUI only if an overlay actually changed.
srom_finish

# 4. Gestures stay opt-in: nothing happens unless the config enables it.
srom_gesture_config "$SROM_STATE_DIR/gestures.conf" srom240_gestures
srom_log "ALL-IN-ONE complete"
srom_unlock
