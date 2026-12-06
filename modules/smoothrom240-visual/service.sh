#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# SmoothROM v2.4.0 — iOS Visual Assets
# Additive only: copies bundled wallpapers to shared storage. No /system writes.
set -u
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v240_visual.log}"
srom_detect_sdk
srom_lock visual
srom_log "service started (MODDIR=$MODDIR SDK=$SMOOTHROM_SDK)"
srom_wait_boot 6
srom_sync_dir "$MODDIR/system/media/wallpapers" "$SROM_SDCARD"/Pictures/SmoothROM/Wallpapers
if [ -d "$MODDIR/assets/fonts" ] && ls "$MODDIR/assets/fonts"/*.ttf >/dev/null 2>&1; then
    srom_log "user font files found - run install-fonts.sh from a root shell, then reboot"
fi
if [ -d "$MODDIR/assets/icons" ] && [ -n "$(ls -A "$MODDIR/assets/icons" 2>/dev/null)" ]; then
    srom_log "icon-pack assets found - import the icon pack in your launcher"
fi
srom_log "wallpapers available in "$SROM_SDCARD"/Pictures/SmoothROM/Wallpapers"
srom_unlock
