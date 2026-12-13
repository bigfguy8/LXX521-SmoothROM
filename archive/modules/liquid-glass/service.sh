#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# SystemUI Liquid Glass (Safe) - standalone KernelSU module.
# Only fabricates color overlays targeting com.android.systemui.
# No /system writes, no APK edits, no smali, no reboot. Fully reversible.
set -eu

MODDIR=${0%/*}
LOG=/cache/sysui_liquid_glass.log
LOCK=/data/local/tmp/sysui_liquid_glass.pid

# Size-capped log writes (256 KiB + one rotated generation).
[ -f "$MODDIR/tuning_common.sh" ] && . "$MODDIR/tuning_common.sh"

[ -f "$MODDIR/sdk_compat.sh" ] && . "$MODDIR/sdk_compat.sh"
smoothrom_detect_sdk 2>/dev/null || SMOOTHROM_SDK=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)
log() {
    if command -v smoothrom_log_rotate >/dev/null 2>&1; then
        smoothrom_log_rotate "$LOG" "$(date): [SYSUI_GLASS] $* (SDK=$SMOOTHROM_SDK)"
    fi
}

# Single-instance guard, full-path process match.
if [ -f "$LOCK" ]; then
    OLD=$(cat "$LOCK" 2>/dev/null || true)
    if [ -n "$OLD" ] && [ -d "/proc/$OLD" ]; then
        CMD=$(tr '\0' ' ' < "/proc/$OLD/cmdline" 2>/dev/null || true)
        case "$CMD" in
            *"$MODDIR/service.sh"*) log "SKIP: already running (PID $OLD)"; exit 0 ;;
        esac
    fi
    log "stale lockfile - removing"
    rm -f "$LOCK"
fi
echo $$ > "$LOCK"
trap 'rm -f "$LOCK"' EXIT INT TERM

log "=== service started ==="
while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done
sleep 8
if ! cmd overlay list >/dev/null 2>&1; then
    log "overlay service unavailable - skipping"
    exit 0
fi

enable_overlay() {
    local n="$1"
    if [ "${SMOOTHROM_SDK36:-0}" = "1" ]; then
        cmd overlay enable --user 0 "com.android.shell:$n" 2>/dev/null || \
        cmd overlay enable "com.android.shell:$n" 2>/dev/null || true
    else
        cmd overlay enable "com.android.shell:$n" 2>/dev/null || true
    fi
}

overlay_is_good() {
    local n="$1" res="$2" want cur sec
    want=$(printf '%s' "$3" | tr 'A-Z' 'a-z'); want=${want#0x}
    cmd overlay list 2>/dev/null | awk -v k="[x] com.android.shell:$n" \
        '$0==k {f=1} END {exit !f}' || return 1
    cur=$(cmd overlay lookup com.android.systemui "$res" 2>/dev/null | tr 'A-Z' 'a-z')
    case "$cur" in *"$want"*) ;; *) return 1 ;; esac
    sec=$(dumpsys overlay 2>/dev/null | awk -v k="com.android.shell:$n:" \
        'index($0,k){f=1} f{print} f&&/^}/{exit}' | grep -F "com.android.systemui")
    [ -n "$sec" ] || return 1
    return 0
}

cleanup_overlay() {
    local n="$1"
    cmd overlay disable "com.android.shell:$n" 2>/dev/null || true
    rm -f /data/resource-cache/com.android.shell-"$n"-* 2>/dev/null || true
    rm -f /data/resource-cache/data@resource-cache@com.android.shell-"$n"-* 2>/dev/null || true
}

CHANGED=0
fabricate() {
    local name="$1" res="$2" value="$3"
    if overlay_is_good "$name" "$res" "$value"; then
        log "unchanged: $name"
        return 0
    fi
    cleanup_overlay "$name"
    if [ "${SMOOTHROM_SDK36:-0}" = "1" ]; then
        cmd overlay fabricate --user 0 --target com.android.systemui --name "$name" "$res" 0x1c "$value" 2>/dev/null
    else
        cmd overlay fabricate --target com.android.systemui --name "$name" "$res" 0x1c "$value" 2>/dev/null
    fi
    local rc=$?
    [ "$rc" -eq 0 ] || { log "FAILED $name rc=$rc"; return "$rc"; }
    enable_overlay "$name"
    CHANGED=1
    log "fabricated+enabled: $name ($value)"
}

# ========================================================================
# Liquid Glass v2.2.4 — Enhanced Liquid Glass Palette
# ========================================================================
# Design goals:
# - True liquid glass translucency (85-95% opacity)
# - iOS-system-blue accent family (#007AFF primary)
# - Frosted glass surfaces with subtle blur appearance
# - QS tiles with frosted blue accent backgrounds
# - Notification text with subtle blue tint for readability
# ========================================================================

# Safe, visible color-only tweaks. Names are unique to this module.
# MediaTek MtkSystemUI resource names (verified in MtkSystemUI.apk resources)
# Keep the exact iOS-blue accent family; raise surface opacity to 90-95% so text
# stays legible over both light and dark wallpapers.

# Network speed indicator — iOS blue with glass translucency (85% opacity)
fabricate sysui_glass_speed com.android.systemui:color/connected_network_primary_color 0xE60A84FF

# Quick Settings dialog button filled background — frosted iOS blue (90% opacity)
fabricate sysui_glass_qs_btn  com.android.systemui:color/qs_dialog_btn_filled_background 0xE60A84FF

# Notification primary text — near-white with subtle iOS blue tint (95% opacity)
fabricate sysui_glass_text   com.android.systemui:color/notification_primary_text_color 0xF2FFFFFF

# Quick Settings tile background — frosted glass with iOS blue tint (88% opacity)
fabricate sysui_glass_qs_bg   com.android.systemui:color/qs_tile_background 0xE0A6D5FF

# Quick Settings tile active icon — vibrant iOS blue (90% opacity)
fabricate sysui_glass_qs_active com.android.systemui:color/qs_tile_active_icon 0xE60A84FF

# Notification shade background — frosted glass (92% opacity)
fabricate sysui_glass_shade_bg com.android.systemui:color/shade_background 0xEB1A2433

# Status bar background — frosted glass (90% opacity)
fabricate sysui_glass_status_bg com.android.systemui:color/status_bar_background 0xE61A2433

if [ "$CHANGED" = "1" ]; then
    log "colors changed - restarting com.android.systemui only (no phone reboot)"
    am force-stop com.android.systemui 2>/dev/null || true
else
    log "no changes - SystemUI left running"
fi
log "=== state ==="

exit 0