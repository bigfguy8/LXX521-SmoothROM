#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# SmoothROM v2.5.0 — SystemUI Ultimate (Liquid Glass)
# Systemless: no /system, /vendor or /product writes, no remounts.
set -u
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v250_systemui.log}"
srom_init systemui || exit 0
srom_wait_boot 5
srom_style_load
srom_pack_palette
srom_pack_systemui
srom_pack_notifications
srom_pack_volume
srom_pack_power
srom_pack_brightness
srom_pack_navbar
srom_pack_dialogs
srom_finish
