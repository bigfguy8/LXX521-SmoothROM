#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# SmoothROM v2.4.0 — SmoothROM iOS Lock Screen v2.4.0
# Systemless: no /system, /vendor or /product writes, no remounts.
set -u
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v240_lockscreen.log}"
srom_init lockscreen || exit 0
srom_wait_boot 5
srom_pack_lockscreen
srom_finish
