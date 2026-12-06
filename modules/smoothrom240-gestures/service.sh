#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# SmoothROM v2.4.0 — iOS Gestures (opt-in)
# Does nothing unless "$SROM_STATE_DIR/gestures.conf" contains ENABLE=1.
set -u
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v240_gestures.log}"
srom_detect_sdk
srom_lock gestures
srom_log "service started (MODDIR=$MODDIR SDK=$SMOOTHROM_SDK)"
srom_wait_boot 8
srom_gesture_config "$SROM_STATE_DIR/gestures.conf" srom240_gestures
srom_log "gesture service complete (changed=$SROM_CHANGED)"
srom_unlock
