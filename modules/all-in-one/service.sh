#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# SmoothROM v2.2.4 ALL-IN-ONE — Unified iOS Glass + Liquid Glass Overlay
# Android 15 (SDK 35) + Android 16 (SDK 36+). No /system writes (EROFS safe).
# Fabricates ALL SystemUI Liquid Glass color overlays idempotently.
# Merged from: SmoothROM main, iOS Glass Overlay, SystemUI Liquid Glass, Glass Bundle
set -eu

MODDIR=${0%/*}
LOG=/cache/all_in_one_overlay.log
LOCK=/data/local/tmp/all_in_one_overlay.pid

# Size-capped log writes (256 KiB + one rotated generation).
[ -f "$MODDIR/tuning_common.sh" ] && . "$MODDIR/tuning_common.sh"

# SDK detection (inherited from service.sh; re-detected on direct launch).
[ -f "$MODDIR/sdk_compat.sh" ] && . "$MODDIR/sdk_compat.sh"
smoothrom_detect_sdk 2>/dev/null || SMOOTHROM_SDK=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)

log() {
    if command -v smoothrom_log_rotate >/dev/null 2>&1; then
        smoothrom_log_rotate "$LOG" "$(date): all-in-one: $* (SDK=$SMOOTHROM_SDK)"
    fi
}

# ---- Single-instance guard (PID lockfile + full-path process match) ----
if [ -f "$LOCK" ]; then
    OLD=$(cat "$LOCK" 2>/dev/null || true)
    if [ -n "$OLD" ] && [ -d "/proc/$OLD" ]; then
        CMDLINE=$(tr '\0' ' ' < "/proc/$OLD/cmdline" 2>/dev/null || true)
        case "$CMDLINE" in
            *"$MODDIR/service.sh"*)
                log "SKIP: already running (PID $OLD, full-path match)"
                exit 0
                ;;
        esac
    fi
fi
if [ -f "$LOCK" ]; then
    OLD=$(cat "$LOCK" 2>/dev/null || true)
    if [ -n "$OLD" ] && [ -d "/proc/$OLD" ]; then
        CMD=$(tr '\0' ' ' < "/proc/$OLD/cmdline" 2>/dev/null || true)
        case "$CMD" in
            *"$MODDIR/service.sh"*)
                log "SKIP: live instance (PID $OLD)"
                exit 0
                ;;
            *)
                log "stale lockfile PID $OLD - removing"
                rm -f "$LOCK"
                ;;
        esac
    else
        log "stale lockfile (PID $OLD not alive) - removing"
        rm -f "$LOCK"
    fi
fi

echo $$ > "$LOCK"
trap 'rm -f "$LOCK"' EXIT INT TERM

log "=== service started (MODDIR=$MODDIR) ==="

# Wait for boot completion
while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 2
done
sleep 8

# SDK 36+ may relocate the overlay service. Probe once, exit cleanly if down.
if ! cmd overlay list >/dev/null 2>&1; then
    log "overlay service unavailable on SDK $SMOOTHROM_SDK - skipping"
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

# True when the named overlay is enabled, targets SystemUI and the effective
# color already equals the desired ARGB value (case-insensitive).
overlay_is_good() {
    local n="$1" res="$2" want cur sec overlay_list
    want=$(printf '%s' "$3" | tr 'A-Z' 'a-z')
    want=${want#0x}
    # Cache overlay list to avoid 2+ syscalls per overlay check
    overlay_list=$(cmd overlay list 2>/dev/null)
    echo "$overlay_list" | awk -v k="[x] com.android.shell:$n" \
        '$0==k {found=1} END {exit !found}' || return 1
    cur=$(cmd overlay lookup com.android.systemui "$res" 2>/dev/null | tr 'A-Z' 'a-z')
    case "$cur" in
        *"$want"*) ;;
        *) return 1 ;;
    esac
    sec=$(dumpsys overlay 2>/dev/null | awk -v key="com.android.shell:$n:" \
        'index($0,key){f=1} f{print} f&&/^}/{exit}' | grep -F "com.android.systemui")
    [ -n "$sec" ] || return 1
    return 0
}

# Disable and delete every fabricated artifact for this overlay name so
# repeated runs never leave duplicate .frro / idmap packages behind.
cleanup_overlay() {
    local n="$1"
    cmd overlay disable "com.android.shell:$n" 2>/dev/null || true
    # Exact name patterns only: a loose *ios_glass_surface* would also delete
    # ios_glass_surface2 artifacts.
    rm -f /data/resource-cache/com.android.shell-"$n"-* 2>/dev/null || true
    rm -f /data/resource-cache/data@resource-cache@com.android.shell-"$n"-* 2>/dev/null || true
}

CHANGED=0

# Remove obsolete fabricated overlays left by earlier experiments so they
# cannot linger as duplicates in `cmd overlay list`.
LEGACY=ios_glass_scrim
if cmd overlay list 2>/dev/null | awk -v k="[x] com.android.shell:$LEGACY" \
    '$0==k {found=1} END {exit !found}'; then
    CHANGED=1
fi
cleanup_overlay "$LEGACY"

# Clear the wallpaper-derived theme source. On LXX521/SW_V13 the secure setting
# `theme_customization_overlay_packages` normally contains
# `color_source=home_wallpaper`, which makes SystemUI re-apply dynamic palette
# resources at runtime and ignore our static RRO colors. Clearing it is
# reversible and idempotent (we only write when the wallpaper source is present).
THEME_SETTING=$(settings get secure theme_customization_overlay_packages 2>/dev/null || echo "")
case "$THEME_SETTING" in
    *home_wallpaper*)
        settings put secure theme_customization_overlay_packages '{}' 2>/dev/null || true
        CHANGED=1
        log "cleared wallpaper-derived color source (was $THEME_SETTING)"
        ;;
esac

# Disable the wallpaper-derived dynamic palette overlays (generated by the
# system per theme source). They target the SAME framework palette resources
# we override, and with equal priority the renderer may pick them. Disabling
# them lets our glass tints render. The system regenerates them on wallpaper
# change — this module re-disables at every boot.
for dyn in com.android.systemui:neutral com.android.systemui:accent \
           com.android.systemui:dynamic; do
    if cmd overlay list 2>/dev/null | grep -q "^\[x\] $dyn"; then
        cmd overlay disable "$dyn" 2>/dev/null || true
        log "disabled dynamic palette overlay: $dyn"
    fi
done

# ========================================================================
# iOS Glass v2.2.4 — Enhanced iOS-style Glass Palette (SystemUI targets)
# ========================================================================
# Design goals:
# - iOS-style glass translucency (90-95% opacity for backgrounds)
# - Vibrant iOS-blue accent family (#007AFF iOS system blue)
# - Near-white foreground text with subtle blue tint
# - Deep glass surfaces for dark mode, frosted for light mode
# - Light/dark mode compatible via Material You palette

# SystemUI Liquid Glass palette (ARGB, 0x1c = TYPE_INT_COLOR_ARGB8).
# Contrast guardrails: backgrounds stay 90-95% opaque (legible over bright
# wallpapers) while keeping a subtle glass translucency; foreground text/handles
# are near-white with an iOS-blue tint. Accent family is unchanged below.

fabricate_systemui() {
    local name="$1" res="$2" typeid="$3" value="$4"
    if overlay_is_good "$name" "$res" "$value"; then
        log "unchanged: $name ($value)"
        return 0
    fi
    cleanup_overlay "$name"
    if [ "${SMOOTHROM_SDK36:-0}" = "1" ]; then
        cmd overlay fabricate --user 0 --target com.android.systemui --name "$name" \
            "$res" "$typeid" "$value" 2>/dev/null
    else
        cmd overlay fabricate --target com.android.systemui --name "$name" \
            "$res" "$typeid" "$value" 2>/dev/null
    fi
    local rc=$?
    if [ "$rc" -ne 0 ]; then
        log "FAILED fabricate: $name ($res=$value) rc=$rc"
        return "$rc"
    fi
    enable_overlay "$name"
    CHANGED=1
    log "fabricated+enabled: $name ($res=$value)"
    return 0
}

# SystemUI overlays — iOS Glass
fabricate_systemui ios_glass_clock   com.android.systemui:color/status_bar_clock_color                        0x1c 0xFFE8F4FF
fabricate_systemui ios_glass_shade   com.android.systemui:color/shade_scrim_background_dark                  0x1c 0xEB1A2433
fabricate_systemui ios_glass_surface com.android.systemui:color/settingslib_materialColorSurfaceContainerHighest 0x1c 0xF52A3B52
fabricate_systemui ios_glass_navbar  com.android.systemui:color/navigation_bar_home_handle_dark_color  0x1c 0xFFEAF6FF
fabricate_systemui ios_glass_notification com.android.systemui:color/notification_legacy_background_color 0x1c 0xF51A2433

# ========================================================================
# Liquid Glass v2.2.4 — Enhanced Liquid Glass Palette (SystemUI targets)
# ========================================================================
# Design goals:
# - True liquid glass translucency (85-95% opacity)
# - iOS-system-blue accent family (#007AFF primary)
# - Frosted glass surfaces with subtle blur appearance
# - QS tiles with frosted blue accent backgrounds
# - Notification text with subtle blue tint for readability

# Safe, visible color-only tweaks. Names are unique to this module.
# MediaTek MtkSystemUI resource names (verified in MtkSystemUI.apk resources)

# Network speed indicator — iOS blue with glass translucency (85% opacity)
fabricate_systemui sysui_glass_speed   com.android.systemui:color/connected_network_primary_color 0x1c 0xE60A84FF

# Quick Settings dialog button filled background — frosted iOS blue (90% opacity)
fabricate_systemui sysui_glass_qs_btn  com.android.systemui:color/qs_dialog_btn_filled_background 0x1c 0xE60A84FF

# Notification primary text — near-white with subtle iOS blue tint (95% opacity)
fabricate_systemui sysui_glass_text    com.android.systemui:color/notification_primary_text_color 0x1c 0xFFF6FAFF

# Quick Settings tile background — frosted glass with iOS blue tint (88% opacity)
fabricate_systemui sysui_glass_qs_bg   com.android.systemui:color/qs_tile_background 0x1c 0xE0A6D5FF

# Quick Settings tile active icon — vibrant iOS blue (90% opacity)
fabricate_systemui sysui_glass_qs_active com.android.systemui:color/qs_tile_active_icon 0x1c 0xE60A84FF

# Notification shade background — frosted glass (92% opacity)
fabricate_systemui sysui_glass_shade_bg com.android.systemui:color/shade_background 0x1c 0xEB1A2433

# Status bar background — frosted glass (90% opacity)
fabricate_systemui sysui_glass_status_bg com.android.systemui:color/status_bar_background 0x1c 0xE61A2433

# ========================================================================
# Framework tints — iOS Glass v2.2.4 Enhanced Palette (Android framework targets)
# ========================================================================
# iOS System Blue: #007AFF (primary), #60A7FF (light), #0056CC (dark)
# Glass surfaces: 90-95% opacity for legibility

fabricate_framework() {
    local name="$1" res="$2" value="$3"
    local want cur
    want=$(printf '%s' "$value" | tr 'A-Z' 'a-z'); want=${want#0x}
    cur=$(cmd overlay lookup android "$res" 2>/dev/null | tr 'A-Z' 'a-z')
    case "$cur" in
        *"$want"*) return 0 ;;
    esac
    cleanup_overlay "$name"
    cmd overlay fabricate --target android --name "$name" "$res" 0x1c "$value" 2>/dev/null || true
    enable_overlay "$name"
    CHANGED=1
    log "fabricated+enabled: $name ($res=$value)"
}

# Framework tints — iOS System Blue family
fabricate_framework ios_glass_surface2 android:color/system_neutral1_900 0xff1a2433
fabricate_framework ios_glass_accent   android:color/system_accent1_100  0xffa6d5ff
fabricate_framework ios_glass_accent2  android:color/system_accent1_200  0xff6db3f2
fabricate_framework ios_glass_accent3  android:color/system_accent1_500  0xff0a84ff
fabricate_framework ios_glass_accent4  android:color/system_accent1_300  0xff4aa3ff
fabricate_framework ios_glass_bg       android:color/system_background_dark 0xff0e1520

# Restart SystemUI ONLY when something actually changed. Never reboot the phone.
if [ "$CHANGED" = "1" ]; then
    log "overlay state changed - restarting com.android.systemui (no phone reboot)"
    am force-stop com.android.systemui 2>/dev/null || true
else
    log "no overlay changes - SystemUI left running"
fi

log "=== Overlay state ==="
log "state: $(cmd overlay list 2>/dev/null | grep -iE 'ios_glass|sysui_glass' | tr '\n' ' ')"
log "=== service complete (changed=$CHANGED) ==="
exit 0