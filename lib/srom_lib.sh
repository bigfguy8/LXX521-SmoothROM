#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# ==========================================================================
# SmoothROM v2.4.1 "Device Validation" shared runtime library.
#
# Sourced by every module's service.sh / uninstall.sh. All operations are
# systemless: runtime resource overlays (RRO via `cmd overlay`) and a small
# number of Secure Settings writes that are backed up before being changed.
# Nothing in /system, /vendor or /product is ever written or remounted.
# ==========================================================================

SROM_VERSION="2.4.1"
SROM_STATE_DIR="${SROM_STATE_DIR:-/data/adb/smoothrom}"
SROM_SDCARD="${SROM_SDCARD:-/sdcard}"
SROM_LOG_MAX=${SROM_LOG_MAX:-262144}
SROM_LOG_FILE=${SROM_LOG_FILE:-/cache/smoothrom_v241.log}
SROM_CHANGED=${SROM_CHANGED:-0}

# --------------------------------------------------------------------------
# Logging (size-capped, one rotation)
# --------------------------------------------------------------------------
srom_log() {
    _srom_line="$(date 2>/dev/null): [v${SROM_VERSION}] $*"
    _srom_sz=0
    [ -f "$SROM_LOG_FILE" ] && _srom_sz=$(wc -c < "$SROM_LOG_FILE" 2>/dev/null || echo 0)
    case "$_srom_sz" in ''|*[!0-9]*) _srom_sz=0 ;; esac
    if [ "$_srom_sz" -ge "$SROM_LOG_MAX" ]; then
        rm -f "$SROM_LOG_FILE.2" 2>/dev/null || true
        [ -f "$SROM_LOG_FILE.1" ] && mv "$SROM_LOG_FILE.1" "$SROM_LOG_FILE.2" 2>/dev/null || true
        mv "$SROM_LOG_FILE" "$SROM_LOG_FILE.1" 2>/dev/null || true
        : > "$SROM_LOG_FILE" 2>/dev/null || true
    fi
    printf '%s\n' "$_srom_line" >> "$SROM_LOG_FILE" 2>/dev/null || true
}

# --------------------------------------------------------------------------
# SDK detection
# --------------------------------------------------------------------------
srom_detect_sdk() {
    if [ -z "${SMOOTHROM_SDK:-}" ]; then
        _sdk=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)
        case "$_sdk" in ''|*[!0-9]*) _sdk=0 ;; esac
        SMOOTHROM_SDK=$_sdk
        unset _sdk
    fi
    if [ "${SMOOTHROM_SDK:-0}" -ge 36 ] 2>/dev/null; then
        SMOOTHROM_SDK36=1
    else
        SMOOTHROM_SDK36=0
    fi
    export SMOOTHROM_SDK SMOOTHROM_SDK36
}

# Wait for Android to finish booting (capped so a stuck boot never leaves a
# stray process behind). Optional argument: extra settle seconds (default 4).
srom_wait_boot() {
    _settle=${1:-4}
    _i=0
    while [ "$(getprop sys.boot_completed 2>/dev/null)" != "1" ] && [ "$_i" -lt 150 ]; do
        sleep 2
        _i=$((_i + 1))
    done
    [ "$_i" -ge 150 ] && srom_log "boot wait timed out - continuing anyway"
    sleep "$_settle"
    unset _settle _i
    return 0
}

# --------------------------------------------------------------------------
# Single-instance PID lock
# --------------------------------------------------------------------------
srom_lock() {
    _key=${1:-smoothrom}
    SROM_LOCK=/data/local/tmp/srom240_"$_key".pid
    if [ -f "$SROM_LOCK" ]; then
        _old=$(cat "$SROM_LOCK" 2>/dev/null || true)
        if [ -n "$_old" ] && [ -d "/proc/$_old" ]; then
            _cmd=$(tr '\0' ' ' < "/proc/$_old/cmdline" 2>/dev/null || true)
            case "$_cmd" in
                *"$MODDIR/service.sh"*)
                    srom_log "already running (PID $_old) - exiting"
                    exit 0
                    ;;
            esac
        fi
        rm -f "$SROM_LOCK" 2>/dev/null || true
    fi
    echo $$ > "$SROM_LOCK" 2>/dev/null || true
    trap 'srom_unlock' EXIT INT TERM
    unset _key _old _cmd
}

srom_unlock() {
    [ -n "${SROM_LOCK:-}" ] && rm -f "$SROM_LOCK" 2>/dev/null || true
}

# Common start-up: SDK detection, lock, overlay service readiness.
# Returns 0 when the module should continue, 1 when overlays are unavailable.
srom_init() {
    _key=${1:-module}
    srom_detect_sdk
    srom_lock "$_key"
    srom_log "service started (MODDIR=$MODDIR SDK=$SMOOTHROM_SDK)"
    if ! cmd overlay list >/dev/null 2>&1; then
        srom_log "overlay service unavailable - skipping"
        return 1
    fi
    return 0
}

# --------------------------------------------------------------------------
# Resource probing (runtime firmware verification)
# --------------------------------------------------------------------------
srom_lookup_probe() {
    [ -n "${SROM_LOOKUP_OK:-}" ] && return 0
    if cmd overlay lookup 2>&1 | grep -qi 'unknown command'; then
        SROM_LOOKUP_OK=0
    else
        SROM_LOOKUP_OK=1
    fi
    export SROM_LOOKUP_OK
}

# Return 0 only when the resource is present on THIS firmware. When the
# lookup subcommand is unavailable we return 0 and let fabricate fail safely.
srom_resource_exists() {
    # Distinct names: POSIX sh has no locals, so reusing _pkg/_res here would
    # clobber the caller's values (service.sh runs under set -u).
    _re_pkg=$1
    _re_res=$2
    srom_lookup_probe
    if [ "${SROM_LOOKUP_OK:-1}" = "1" ]; then
        # Android requires a fully-qualified resource: package:type/name.
        # Firmware variants differ; accept a bare type/name and qualify it.
        case "$_re_res" in
            *:*) ;;
            *) _re_res="$_re_pkg:$_re_res" ;;
        esac
        cmd overlay lookup "$_re_pkg" "$_re_res" >/dev/null 2>&1
        _re_rc=$?
    else
        _re_rc=0
    fi
    unset _re_pkg _re_res
    return "$_re_rc"
}

# --------------------------------------------------------------------------
# Overlay helpers
# --------------------------------------------------------------------------
srom_enable() {
    if [ "${SMOOTHROM_SDK36:-0}" = "1" ]; then
        cmd overlay enable --user 0 "com.android.shell:$1" 2>/dev/null || \
        cmd overlay enable "com.android.shell:$1" 2>/dev/null || true
    else
        cmd overlay enable "com.android.shell:$1" 2>/dev/null || true
    fi
}

srom_cleanup() {
    cmd overlay disable "com.android.shell:$1" 2>/dev/null || true
    rm -f /data/resource-cache/com.android.shell-"$1"-* 2>/dev/null || true
    rm -f /data/resource-cache/data@resource-cache@com.android.shell-"$1"-* 2>/dev/null || true
}

# True when overlay <name> is enabled and the effective value of target
# package <pkg>:<res> already equals <want> (case-insensitive ARGB compare).
srom_is_good() {
    _ig_n=$1; _ig_res=$2; _ig_pkg=$3; _ig_want=$4
    _ig_res=${_ig_res#*:}
    _ig_want=$(printf '%s' "$_ig_want" | tr 'A-Z' 'a-z'); _ig_want=${_ig_want#0x}
    cmd overlay list 2>/dev/null | awk -v k="[x] com.android.shell:$_ig_n" \
        '$0==k {f=1} END {exit !f}' || return 1
    case "$_ig_res" in
        *:*) ;;
        *) _ig_res="$_ig_pkg:$_ig_res" ;;
    esac
    _ig_cur=$(cmd overlay lookup "$_ig_pkg" "$_ig_res" 2>/dev/null | tr 'A-Z' 'a-z')
    case "$_ig_cur" in *"$_ig_want"*) return 0 ;; *) return 1 ;; esac
}

# Fabricate a colour resource. <pkg> target, <res> simple name (color/foo).
srom_fabricate() {
    _name=$1; _pkg=$2; _res=$3; _val=$4
    _res=${_res#*:}
    if ! srom_resource_exists "$_pkg" "$_res"; then
        srom_log "skip $_name ($_pkg:$_res absent on this firmware)"
        return 0
    fi
    if srom_is_good "$_name" "$_res" "$_pkg" "$_val"; then
        srom_log "unchanged $_name"
        return 0
    fi
    srom_cleanup "$_name"
    if [ "${SMOOTHROM_SDK36:-0}" = "1" ]; then
        cmd overlay fabricate --user 0 --target "$_pkg" --name "$_name" \
            "$_pkg:$_res" 0x1c "$_val" 2>/dev/null
    else
        cmd overlay fabricate --target "$_pkg" --name "$_name" \
            "$_pkg:$_res" 0x1c "$_val" 2>/dev/null
    fi
    if [ $? -ne 0 ]; then
        srom_log "FAILED $_name ($_pkg:$_res=$_val)"
        return 1
    fi
    srom_enable "$_name"
    SROM_CHANGED=1
    srom_log "enabled $_name ($_pkg:$_res=$_val)"
    unset _name _pkg _res _val
    return 0
}

srom_sysui() { srom_fabricate "$1" com.android.systemui "$2" "$3"; }
srom_fw()    { srom_fabricate "$1" android "$2" "$3"; }

# --------------------------------------------------------------------------
# Palette / theme helpers
# --------------------------------------------------------------------------
# Disable wallpaper-derived dynamic palette overlays and clear the theme source
# so static RRO colours are honoured. Idempotent and reversible.
srom_fix_dynamic_palette() {
    _ts=$(settings get secure theme_customization_overlay_packages 2>/dev/null || echo "")
    case "$_ts" in
        *home_wallpaper*)
            # Back up the original value once; uninstall restores it.
            srom_setting_backup srom240_theme theme_customization_overlay_packages
            settings put secure theme_customization_overlay_packages '{}' 2>/dev/null || true
            srom_log "cleared wallpaper-derived colour source (backup kept)"
            ;;
    esac
    for _d in com.android.systemui:neutral com.android.systemui:accent com.android.systemui:dynamic; do
        if cmd overlay list 2>/dev/null | grep -q "^\[x\] $_d"; then
            cmd overlay disable "$_d" 2>/dev/null || true
            srom_log "disabled dynamic palette: $_d"
        fi
    done
    unset _ts _d
}

# Disable colour overlays left by the v2.2.x visual modules. Their names are
# superseded by the srom240_* set; leaving them enabled creates two overlays
# for the same resource, so the effective colour becomes order-dependent.
srom_cleanup_legacy() {
    for _lp in ios_glass_ sysui_glass_; do
        if cmd overlay list 2>/dev/null | grep -q "com.android.shell:$_lp"; then
            srom_disable_prefix "$_lp"
            SROM_CHANGED=1
            srom_log "disabled legacy overlay prefix $_lp (superseded by v2.4.1)"
        fi
    done
    unset _lp
}

# Disable every fabricated overlay whose name starts with the given prefix.
srom_disable_prefix() {
    _pfx=$1
    cmd overlay list 2>/dev/null | sed -n "s/^\[.\][[:space:]]*com\.android\.shell:\(${_pfx}[^ ]*\).*/\1/p" | \
    while IFS= read -r _n; do
        [ -n "$_n" ] || continue
        srom_cleanup "$_n"
        srom_log "removed $_n"
    done
    unset _pfx
}

# Restart SystemUI only if something actually changed. Never reboots.
srom_finish() {
    if [ "${SROM_CHANGED:-0}" = "1" ]; then
        srom_log "changes applied - restarting com.android.systemui"
        am force-stop com.android.systemui 2>/dev/null || true
    else
        srom_log "no changes - SystemUI left running"
    fi
    srom_log "service complete (changed=$SROM_CHANGED)"
}

# --------------------------------------------------------------------------
# Secure settings backup / restore (used by the opt-in gesture module)
# --------------------------------------------------------------------------
srom_setting_file() {
    printf '%s/backup/%s.%s' "$SROM_STATE_DIR" "$1" "$2"
}

srom_setting_backup() {
    _sb_module=$1; _sb_key=$2
    _sb_dir="$SROM_STATE_DIR/backup"
    mkdir -p "$_sb_dir" 2>/dev/null || return 1
    _sb_f=$(srom_setting_file "$_sb_module" "$_sb_key")
    [ -f "$_sb_f" ] && { unset _sb_module _sb_key _sb_dir _sb_f; return 0; }
    _sb_v=$(settings get secure "$_sb_key" 2>/dev/null) || {
        unset _sb_module _sb_key _sb_dir _sb_f _sb_v; return 1; }
    printf '%s' "$_sb_v" > "$_sb_f" 2>/dev/null || {
        unset _sb_module _sb_key _sb_dir _sb_f _sb_v; return 1; }
    srom_log "backed up secure/$_sb_key=$_sb_v"
    unset _sb_module _sb_key _sb_dir _sb_f _sb_v
    return 0
}

srom_setting_apply() {
    # Deliberately prefixed names: srom_setting_backup() unsets its own
    # scratch variables, and a shared name would be clobbered on return.
    _sa_module=$1; _sa_key=$2; _sa_want=$3
    _sa_cur=$(settings get secure "$_sa_key" 2>/dev/null || echo "")
    if [ "$_sa_cur" = "$_sa_want" ]; then
        srom_log "secure/$_sa_key already $_sa_want"
        unset _sa_module _sa_key _sa_want _sa_cur
        return 0
    fi
    srom_setting_backup "$_sa_module" "$_sa_key" || {
        srom_log "skip secure/$_sa_key (backup failed)"
        unset _sa_module _sa_key _sa_want _sa_cur
        return 1
    }
    if settings put secure "$_sa_key" "$_sa_want" 2>/dev/null; then
        srom_log "secure/$_sa_key=$_sa_want (was $_sa_cur)"
        SROM_CHANGED=1
    else
        srom_log "FAILED secure/$_sa_key=$_sa_want"
    fi
    unset _sa_module _sa_key _sa_want _sa_cur
}

srom_setting_restore_all() {
    _module=$1
    _dir="$SROM_STATE_DIR/backup"
    [ -d "$_dir" ] || { unset _module _dir; return 0; }
    for _f in "$_dir/$_module".*; do
        [ -f "$_f" ] || continue
        _key=${_f##*/}; _key=${_key#$_module.}
        _v=$(cat "$_f" 2>/dev/null || echo "")
        case "$_v" in
            ''|null) settings delete secure "$_key" 2>/dev/null || true ;;
            *)       settings put secure "$_key" "$_v" 2>/dev/null || true ;;
        esac
        rm -f "$_f" 2>/dev/null || true
        srom_log "restored secure/$_key"
    done
    unset _module _dir _f _key _v
}

# --------------------------------------------------------------------------
# User-storage asset helpers (additive; never deletes user files)
# --------------------------------------------------------------------------
# Copy files from src dir to dst dir, skipping anything that already exists.
srom_sync_dir() {
    _src=$1; _dst=$2
    [ -d "$_src" ] || { unset _src _dst; return 0; }
    mkdir -p "$_dst" 2>/dev/null || { srom_log "cannot create $_dst"; unset _src _dst; return 1; }
    _n=0
    for _f in "$_src"/*; do
        [ -f "$_f" ] || continue
        _b=${_f##*/}
        if [ ! -e "$_dst/$_b" ]; then
            if cp "$_f" "$_dst/$_b" 2>/dev/null; then
                _n=$((_n + 1))
            fi
        fi
    done
    [ "$_n" -gt 0 ] && srom_log "copied $_n new file(s) to $_dst"
    unset _src _dst _f _b _n
    return 0
}

# Ask MediaStore to index freshly copied sounds so pickers can see them.
srom_scan_media() {
    for _f in "$@"; do
        [ -f "$_f" ] || continue
        am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE \
            -d "file://$_f" >/dev/null 2>&1 || true
    done
    unset _f
}

# Apply the opt-in gesture configuration. The file is INACTIVE unless it
# contains ENABLE=1. Only `secure:<key>=<value>` lines are applied, and every
# original value is backed up first (restored by uninstall.sh).
srom_gesture_config() {
    _conf=${1:-$SROM_STATE_DIR/gestures.conf}
    _mod=${2:-srom240_gestures}
    if [ ! -f "$_conf" ]; then
        srom_log "gesture config absent ($_conf) - gestures untouched"
        unset _conf _mod
        return 0
    fi
    _en=$(sed -n 's/^[[:space:]]*ENABLE[[:space:]]*=[[:space:]]*//p' "$_conf" 2>/dev/null | head -n 1 | tr -d '\r ')
    if [ "$_en" != "1" ]; then
        srom_log "gestures inactive (ENABLE=${_en:-unset}) - nothing changed"
        unset _conf _mod _en
        return 0
    fi
    while IFS= read -r _line || [ -n "$_line" ]; do
        case "$_line" in ''|\#*) continue ;; esac
        _key=${_line%%=*}
        _val=${_line#*=}
        _key=$(printf '%s' "$_key" | tr -d ' \r')
        case "$_key" in
            secure:*)
                _val=${_val# }
                _val=${_val% }
                [ -n "$_val" ] && srom_setting_apply "$_mod" "${_key#secure:}" "$_val"
                ;;
        esac
    done < "$_conf"
    unset _conf _mod _en _line _key _val
}

# Return 0 when a standalone module directory is installed and not scheduled
# for removal. Used by the ALL-IN-ONE uninstall hook so it never disables
# overlays that belong to a module the user kept installed.
srom_module_installed() {
    _mi_dir="${SMOOTHROM_MODULES_DIR:-/data/adb/modules}/$1"
    [ -d "$_mi_dir" ] && [ ! -f "$_mi_dir/remove" ]
    _mi_rc=$?
    unset _mi_dir
    return $_mi_rc
}

# Return 0 when the named pack is listed in /data/adb/smoothrom/disabled.conf.
# One pack name per line (systemui, lockscreen, statusbar, controlcenter,
# battery). Absent file means every pack is enabled.
srom_pack_disabled() {
    _pd=$SROM_STATE_DIR/disabled.conf
    [ -f "$_pd" ] || { unset _pd; return 1; }
    grep -qx "$1" "$_pd" 2>/dev/null
    _pd_rc=$?
    unset _pd
    return $_pd_rc
}

# --------------------------------------------------------------------------
# Overlay packs
# --------------------------------------------------------------------------
# Overlay names are shared between the individual modules and the ALL-IN-ONE
# build: installing both is idempotent (srom_is_good skips identical overlays)
# and there are never duplicate overlays for the same resource.
#
# Palette: iOS system blue #0A84FF / #4AA3FF / #A6D5FF / #6DB3F2,
#          deep glass background #0E1520, frosted panel #1A2433.

srom_pack_systemui() {
    if srom_pack_disabled systemui; then
        srom_disable_prefix srom240_sysui
        srom_disable_prefix srom240_fw
        srom_log "pack systemui disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_cleanup_legacy
    srom_log "-- pack: SystemUI Ultimate"
    srom_fix_dynamic_palette
    srom_sysui srom240_sysui_clock    color/status_bar_clock_color                            0xFFF2F7FF
    srom_sysui srom240_sysui_shade    color/shade_scrim_background_dark                      0xE61A2433
    srom_sysui srom240_sysui_surface  color/settingslib_materialColorSurfaceContainerHighest 0xF02A3B52
    srom_sysui srom240_sysui_navbar   color/navigation_bar_home_handle_dark_color            0xFFF2F7FF
    srom_sysui srom240_sysui_notif    color/notification_legacy_background_color             0xF01A2433
    srom_fw    srom240_fw_neutral900  color/system_neutral1_900                              0xFF1A2433
    srom_fw    srom240_fw_accent100   color/system_accent1_100                               0xFFA6D5FF
    srom_fw    srom240_fw_accent200   color/system_accent1_200                               0xFF6DB3F2
    srom_fw    srom240_fw_accent300   color/system_accent1_300                               0xFF4AA3FF
    srom_fw    srom240_fw_accent500   color/system_accent1_500                               0xFF0A84FF
    srom_fw    srom240_fw_bgdark      color/system_background_dark                           0xFF0E1520
    # LXX521 / MTK SystemUI resources verified on SW_V13 (skipped elsewhere).
    srom_sysui srom240_sysui_navicon    color/navigation_bar_icon_color           0xFFF2F7FF
    srom_sysui srom240_sysui_themeicon  color/themed_icon_color                   0xFF0A84FF
    srom_sysui srom240_sysui_themeiconbg color/themed_icon_background_color       0xFF0E1520
}

srom_pack_lockscreen() {
    if srom_pack_disabled lockscreen; then
        srom_disable_prefix srom240_lock
        srom_log "pack lockscreen disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_cleanup_legacy
    srom_log "-- pack: iOS Lock Screen"
    srom_sysui srom240_lock_clock    color/keyguard_clock_color               0xFFF2F7FF
    srom_sysui srom240_lock_digital  color/keyguard_clock_digital_color       0xFFF2F7FF
    srom_sysui srom240_lock_analog   color/keyguard_clock_analog_color        0xFFF2F7FF
    srom_sysui srom240_lock_pin      color/keyguard_pin_color                 0xFF0A84FF
    srom_sysui srom240_lock_pattern  color/keyguard_pattern_color             0xFF4AA3FF
    srom_sysui srom240_lock_lockicon color/keyguard_lock_icon_color           0xFFF2F7FF
    srom_sysui srom240_lock_afford   color/keyguard_affordance_icon_color     0xFFA6D5FF
    srom_sysui srom240_lock_shortcut color/lockscreen_shortcut_icon_color     0xFFF2F7FF
    srom_sysui srom240_lock_hint     color/wallpaper_lock_hint_text_color     0xFFA6D5FF
    # LXX521 / MTK keyguard resources verified on SW_V13 (skipped elsewhere).
    srom_sysui srom240_lock_shadow   color/keyguard_shadow_color                             0xB3000000
    srom_sysui srom240_lock_uswitch  color/keyguard_user_switcher_background_gradient_color  0xB31A2433
    srom_sysui srom240_lock_bouncer  color/bouncer_password_focus_color                       0xFF0A84FF
    srom_sysui srom240_lock_avatar   color/kg_user_switcher_avatar_icon_color                 0xFFF2F7FF
}

srom_pack_statusbar() {
    if srom_pack_disabled statusbar; then
        srom_disable_prefix srom240_sb
        srom_log "pack statusbar disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_cleanup_legacy
    srom_log "-- pack: iOS Status Bar"
    srom_sysui srom240_sb_icon     color/status_bar_icon_color                  0xFFF2F7FF
    srom_sysui srom240_sb_notif    color/status_bar_notification_icon_color     0xFFF2F7FF
    srom_sysui srom240_sb_net      color/connected_network_primary_color        0xFF0A84FF
    srom_sysui srom240_sb_bg       color/status_bar_background                  0xE01A2433
    # LXX521 / MTK verified resource.
    srom_sysui srom240_sb_speed    color/status_bar_network_speed_color         0xFFF2F7FF
}

srom_pack_controlcenter() {
    if srom_pack_disabled controlcenter; then
        srom_disable_prefix srom240_cc
        srom_log "pack controlcenter disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_cleanup_legacy
    srom_log "-- pack: iOS Control Center"
    srom_sysui srom240_cc_tile     color/qs_tile_background                     0xDCA6D5FF
    srom_sysui srom240_cc_tileon   color/qs_tile_active_icon                    0xFF0A84FF
    srom_sysui srom240_cc_qsbtn    color/qs_dialog_btn_filled_background        0xFF0A84FF
    srom_sysui srom240_cc_shade    color/shade_background                       0xE61A2433
    srom_sysui srom240_cc_text     color/notification_primary_text_color        0xFFF6FAFF
    srom_sysui srom240_cc_header   color/qs_header_clock_color                  0xFFF2F7FF
    # LXX521 / MTK verified resources.
    srom_sysui srom240_cc_volbg    color/volume_dialog_background_color         0xE61A2433
    srom_sysui srom240_cc_qstext   color/qs_dialog_btn_filled_text_color        0xFFF2F7FF
}

srom_pack_battery() {
    if srom_pack_disabled battery; then
        srom_disable_prefix srom240_bat
        srom_log "pack battery disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_cleanup_legacy
    srom_log "-- pack: iOS Battery & Charging"
    srom_sysui srom240_bat_icon    color/battery_icon_color                     0xFFF2F7FF
    srom_sysui srom240_bat_text    color/battery_text_color                     0xFFF2F7FF
    srom_sysui srom240_bat_charge  color/battery_charging_color                 0xFF30D158
    srom_sysui srom240_bat_anim    color/charging_animation_color               0xFF0A84FF
    srom_sysui srom240_bat_animbg  color/charging_animation_background_color    0xFF0E1520
    srom_sysui srom240_bat_level   color/battery_level_text_color               0xFFF2F7FF
    # LXX521 / MTK verified battery resources (skipped elsewhere).
    srom_sysui srom240_bat_bvcharge color/bv_battery_charging_color              0xFF30D158
    srom_sysui srom240_bat_bvlow    color/bv_battery_low_color                   0xFFFF9F0A
    srom_sysui srom240_bat_bvsave   color/bv_battery_save_color                  0xFF30D158
    srom_sysui srom240_bat_bvwarn   color/bv_battery_warning_color               0xFFFF3B30
    srom_sysui srom240_bat_saver    color/batterymeter_saver_color               0xFF30D158
}

# ALL-IN-ONE convenience entry point.
srom_pack_all() {
    srom_pack_systemui
    srom_pack_lockscreen
    srom_pack_statusbar
    srom_pack_controlcenter
    srom_pack_battery
}
