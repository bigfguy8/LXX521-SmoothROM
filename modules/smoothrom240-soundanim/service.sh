#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# SmoothROM v2.4.1 — iOS Sounds & Boot Animation
# Sounds are copied to shared storage (additive). The boot animation lives in
# system/media/bootanimation.zip and is only used when KernelSU's systemless
# overlay is active. No firmware partition is written or remounted.
set -u
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v241_soundanim.log}"
srom_detect_sdk
srom_lock soundanim
srom_log "service started (MODDIR=$MODDIR SDK=$SMOOTHROM_SDK)"
srom_wait_boot 6
srom_sync_dir "$MODDIR/assets/sounds/ringtones"      "$SROM_SDCARD"/Ringtones
srom_sync_dir "$MODDIR/assets/sounds/notifications" "$SROM_SDCARD"/Notifications
srom_sync_dir "$MODDIR/assets/sounds/alarms"        "$SROM_SDCARD"/Alarms
srom_scan_media "$SROM_SDCARD"/Ringtones/*.ogg "$SROM_SDCARD"/Notifications/*.ogg "$SROM_SDCARD"/Alarms/*.ogg
if [ -f "$MODDIR/system/media/bootanimation.zip" ]; then
    srom_log "boot animation staged (system/media/bootanimation.zip)"
else
    srom_log "no boot animation in this build"
fi
srom_unlock
