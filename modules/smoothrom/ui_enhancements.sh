#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
set -eu
log() { echo "[UI_ENHANCE] $*"; }
settings put global window_animation_scale 0.5 2>/dev/null || true
settings put global transition_animation_scale 0.5 2>/dev/null || true
settings put global animator_duration_scale 0.5 2>/dev/null || true
settings put secure status_bar_show_battery_percent 1 2>/dev/null || true
settings put secure sysui_qs_tiles "wifi,bluetooth,cell,rotation,flashlight,hotspot,airplane,nfc,location,dnd,sync,screenrecord,power_save,dark_mode,eye_comfort" 2>/dev/null || true
settings put global window_animation_scale 0.5 2>/dev/null || true
settings put global transition_animation_scale 0.5 2>/dev/null || true
settings put global animator_duration_scale 0.5 2>/dev/null || true
log "UI enhancements applied"