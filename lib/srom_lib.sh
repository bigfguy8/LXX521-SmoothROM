#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# ==========================================================================
# SmoothROM v2.5.0 "iOS Ultimate SystemUI" shared runtime library.
#
# Sourced by every module's service.sh / uninstall.sh. All operations are
# systemless: runtime resource overlays (RRO via `cmd overlay`) and a small
# number of Secure Settings writes that are backed up before being changed.
# Nothing in /system, /vendor or /product is ever written or remounted.
# ==========================================================================

SROM_VERSION="2.5.0"
SROM_STATE_DIR="${SROM_STATE_DIR:-/data/adb/smoothrom}"
SROM_SDCARD="${SROM_SDCARD:-/sdcard}"
SROM_LOG_MAX=${SROM_LOG_MAX:-262144}
SROM_LOG_FILE=${SROM_LOG_FILE:-/cache/smoothrom_v250.log}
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
    SROM_LOCK=/data/local/tmp/srom250_"$_key".pid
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
# Design system: seven selectable Liquid Glass palettes
# --------------------------------------------------------------------------
# Select with STYLE=<name> in /data/adb/smoothrom/style.conf (or export
# SROM_STYLE).  ios | crystal | frosted | neon | aqua | minimal | aurora
#
# Every value below was checked against framework-res on this firmware with
# `cmd overlay lookup`. Palette resources are paired *_light / *_dark so the
# system keeps a coherent light and dark theme instead of one forced mode.

srom_style_load() {
    _sl=${SROM_STYLE:-}
    if [ -z "$_sl" ] && [ -f "$SROM_STATE_DIR/style.conf" ]; then
        _sl=$(sed -n 's/^[[:space:]]*STYLE[[:space:]]*=[[:space:]]*//p' \
            "$SROM_STATE_DIR/style.conf" 2>/dev/null | head -n 1 | tr -d ' \r')
    fi
    case "$_sl" in
        ios|crystal|frosted|neon|aqua|minimal|aurora) ;;
        *) _sl=ios ;;
    esac
    SROM_STYLE=$_sl
    export SROM_STYLE
    srom_palette_values "$_sl"
    unset _sl
}

# Set the palette globals. All values are opaque ARGB.
srom_palette_values() {
    case "$1" in
    ios)
        SROM_P=0xFF0A6FD6; SROM_PD=0xFF4AA3FF; SROM_OPD=0xFF001A33
        SROM_S=0xFF2F6FB5; SROM_SD=0xFF6DB3F2
        SROM_T=0xFF5E5CE6; SROM_TD=0xFFA6A5FF
        SROM_BGL=0xFFF5F8FF; SROM_BGD=0xFF0E1520
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF121B28
        SROM_CLL=0xFFF7FAFF; SROM_CLD=0xFF18222F
        SROM_CHL=0xFFE6EEFB; SROM_CHD=0xFF1F2C3E
        SROM_ONL=0xFF0E1520; SROM_OND=0xFFF2F7FF
        SROM_OVL=0xFF46566B; SROM_OVD=0xFFB9C7D9
        SROM_OUTL=0xFFC3D0E2; SROM_OUTD=0xFF33465E
        SROM_OK=0xFF30D158
        ;;
    crystal)
        SROM_P=0xFF1F7AE0; SROM_PD=0xFF6FB8FF; SROM_OPD=0xFF001A33
        SROM_S=0xFF4B7FB8; SROM_SD=0xFF9CC8F0
        SROM_T=0xFF7A6CF0; SROM_TD=0xFFC0B8FF
        SROM_BGL=0xFFF8FBFF; SROM_BGD=0xFF0A1018
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF101A26
        SROM_CLL=0xFFF2F8FF; SROM_CLD=0xFF16202D
        SROM_CHL=0xFFE4F0FF; SROM_CHD=0xFF1D2A3A
        SROM_ONL=0xFF0B1420; SROM_OND=0xFFF5FAFF
        SROM_OVL=0xFF4A5A70; SROM_OVD=0xFFB6C6D9
        SROM_OUTL=0xFFC9D8EA; SROM_OUTD=0xFF33465C
        SROM_OK=0xFF34C759
        ;;
    frosted)
        SROM_P=0xFF4A6E96; SROM_PD=0xFF8FB4D9; SROM_OPD=0xFF0A1A2A
        SROM_S=0xFF5E7C99; SROM_SD=0xFF9DB9D4
        SROM_T=0xFF6B7F8F; SROM_TD=0xFFB0C2D0
        SROM_BGL=0xFFF2F5F9; SROM_BGD=0xFF12171D
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF1A2027
        SROM_CLL=0xFFEEF2F7; SROM_CLD=0xFF20272F
        SROM_CHL=0xFFE2E9F1; SROM_CHD=0xFF28313B
        SROM_ONL=0xFF171D24; SROM_OND=0xFFEDF3F9
        SROM_OVL=0xFF55616D; SROM_OVD=0xFFB3C0CC
        SROM_OUTL=0xFFC6D0DA; SROM_OUTD=0xFF3A4652
        SROM_OK=0xFF4CAF50
        ;;
    neon)
        SROM_P=0xFF0088A8; SROM_PD=0xFF22E6FF; SROM_OPD=0xFF001A1F
        SROM_S=0xFF7B3FE4; SROM_SD=0xFFC08CFF
        SROM_T=0xFF00A896; SROM_TD=0xFF33FFD6
        SROM_BGL=0xFFF3F4FA; SROM_BGD=0xFF07070C
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF12121C
        SROM_CLL=0xFFE8EBF5; SROM_CLD=0xFF181826
        SROM_CHL=0xFFDCE0EF; SROM_CHD=0xFF202032
        SROM_ONL=0xFF0B0B12; SROM_OND=0xFFEAF6FF
        SROM_OVL=0xFF4C4C63; SROM_OVD=0xFFB4B4CC
        SROM_OUTL=0xFFC5C5D8; SROM_OUTD=0xFF35354C
        SROM_OK=0xFF39FF88
        ;;
    aqua)
        SROM_P=0xFF0087A8; SROM_PD=0xFF4FD8E8; SROM_OPD=0xFF00202A
        SROM_S=0xFF1E7FB8; SROM_SD=0xFF7FD4F0
        SROM_T=0xFF0FA3B1; SROM_TD=0xFF6FF0E6
        SROM_BGL=0xFFEFFBFD; SROM_BGD=0xFF06222B
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF0B2C36
        SROM_CLL=0xFFE7F7FA; SROM_CLD=0xFF10323D
        SROM_CHL=0xFFD6F0F5; SROM_CHD=0xFF163D4A
        SROM_ONL=0xFF052029; SROM_OND=0xFFEAFBFF
        SROM_OVL=0xFF3F6672; SROM_OVD=0xFFA9D3DC
        SROM_OUTL=0xFFB8D8DF; SROM_OUTD=0xFF2A5563
        SROM_OK=0xFF2ED47A
        ;;
    minimal)
        SROM_P=0xFF1A1A1A; SROM_PD=0xFFF2F2F2; SROM_OPD=0xFF000000
        SROM_S=0xFF4D4D4D; SROM_SD=0xFFC9C9C9
        SROM_T=0xFF8A6D1F; SROM_TD=0xFFE8C766
        SROM_BGL=0xFFFAFAFA; SROM_BGD=0xFF0A0A0A
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF131313
        SROM_CLL=0xFFF4F4F4; SROM_CLD=0xFF1A1A1A
        SROM_CHL=0xFFE9E9E9; SROM_CHD=0xFF232323
        SROM_ONL=0xFF111111; SROM_OND=0xFFF5F5F5
        SROM_OVL=0xFF5A5A5A; SROM_OVD=0xFFBDBDBD
        SROM_OUTL=0xFFCFCFCF; SROM_OUTD=0xFF383838
        SROM_OK=0xFF2E7D32
        ;;
    aurora)
        SROM_P=0xFF5B4BD6; SROM_PD=0xFF9C8CFF; SROM_OPD=0xFF0E0A2A
        SROM_S=0xFF008FB3; SROM_SD=0xFF4FD8F0
        SROM_T=0xFF8A3FB8; SROM_TD=0xFFC98CFF
        SROM_BGL=0xFFF5F2FF; SROM_BGD=0xFF0B0A18
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF141227
        SROM_CLL=0xFFEFEAFE; SROM_CLD=0xFF1B1834
        SROM_CHL=0xFFE3DCFB; SROM_CHD=0xFF241F45
        SROM_ONL=0xFF100E1F; SROM_OND=0xFFF0EDFF
        SROM_OVL=0xFF524C6E; SROM_OVD=0xFFBBB4DC
        SROM_OUTL=0xFFCDC5E8; SROM_OUTD=0xFF3A3458
        SROM_OK=0xFF30D158
        ;;
    esac
}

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
    # Dynamic palette creates overlays for BOTH com.android.systemui AND android.
    # Must disable both sets, otherwise android-targeted overlays override our palette.
    for _d in com.android.systemui:neutral com.android.systemui:accent com.android.systemui:dynamic \
              android:neutral android:accent android:dynamic; do
        if cmd overlay list 2>/dev/null | grep -q "^\[x\] $_d"; then
            cmd overlay disable "$_d" 2>/dev/null || true
            srom_log "disabled dynamic palette: $_d"
        fi
    done
    unset _ts _d
}

# Disable colour overlays left by older SmoothROM releases. Their names are
# superseded by the srom250_* set; leaving them enabled creates two overlays
# for the same resource, so the effective colour becomes order-dependent.
# Only *enabled* legacy overlays are touched, so this is a one-time migration
# instead of a SystemUI restart on every boot.
srom_cleanup_legacy() {
    for _lp in srom240_ srom241_ ios_glass_ sysui_glass_; do
        if cmd overlay list 2>/dev/null | grep -q "^\[x\].*com\.android\.shell:$_lp"; then
            srom_disable_prefix "$_lp"
            SROM_CHANGED=1
            srom_log "disabled superseded overlay prefix $_lp (v2.5.0 owns the palette)"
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

# Restart SystemUI so idmaps are reloaded. Never reboots.
srom_restart_sysui() {
    _rs_pid=$(pidof com.android.systemui 2>/dev/null || true)
    if [ -n "$_rs_pid" ]; then
        kill -9 $_rs_pid 2>/dev/null || true
    fi
    unset _rs_pid
}

# Restart SystemUI only if something actually changed. Never reboots.
# `am force-stop com.android.systemui` is a silent no-op on this firmware, so
# the process is killed instead; it respawns immediately with fresh idmaps.
srom_finish() {
    if [ "${SROM_CHANGED:-0}" = "1" ]; then
        _sf_pid=$(pidof com.android.systemui 2>/dev/null || true)
        if [ -n "$_sf_pid" ]; then
            srom_log "changes applied - restarting com.android.systemui (pid $_sf_pid)"
            kill -9 $_sf_pid 2>/dev/null || true
        else
            srom_log "changes applied - SystemUI not running, nothing to restart"
        fi
        unset _sf_pid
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
# Overlay packs (v2.5.0)
# --------------------------------------------------------------------------
# Overlay names are shared between the individual modules and the ALL-IN-ONE
# build: installing both is idempotent (srom_is_good skips identical overlays)
# and there are never duplicate overlays for the same resource.
#
# Only resources verified on this firmware are named here; any name that is
# absent is skipped at runtime by srom_resource_exists(), never invented.

# Load the palette on first use and retire superseded overlay prefixes.
srom_pack_prepare() {
    [ -n "${SROM_P:-}" ] || srom_style_load
    srom_cleanup_legacy
}

# --- framework Material 3 palette (light + dark pairs) --------------------
srom_pack_palette() {
    srom_pack_prepare
    if srom_pack_disabled palette; then
        srom_disable_prefix srom250_fw
        srom_log "pack palette disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_fix_dynamic_palette
    srom_log "-- pack: framework palette ($SROM_STYLE, light+dark)"

    # Light scheme
    srom_fw srom250_fw_primary_l        color/system_primary_light                   "$SROM_P"
    srom_fw srom250_fw_on_primary_l     color/system_on_primary_light               0xFFFFFFFF
    srom_fw srom250_fw_pcont_l          color/system_primary_container_light        "$SROM_CHL"
    srom_fw srom250_fw_on_pcont_l       color/system_on_primary_container_light     "$SROM_ONL"
    srom_fw srom250_fw_secondary_l      color/system_secondary_light                "$SROM_S"
    srom_fw srom250_fw_scont_l          color/system_secondary_container_light      "$SROM_CLL"
    srom_fw srom250_fw_on_scont_l       color/system_on_secondary_container_light   "$SROM_ONL"
    srom_fw srom250_fw_tertiary_l       color/system_tertiary_light                 "$SROM_T"
    srom_fw srom250_fw_tcont_l          color/system_tertiary_container_light       "$SROM_CLL"
    srom_fw srom250_fw_on_tcont_l       color/system_on_tertiary_container_light    "$SROM_ONL"
    srom_fw srom250_fw_bg_l             color/system_background_light               "$SROM_BGL"
    srom_fw srom250_fw_surface_l        color/system_surface_light                  "$SROM_SURL"
    srom_fw srom250_fw_sbright_l        color/system_surface_bright_light           0xFFFFFFFF
    srom_fw srom250_fw_sdim_l           color/system_surface_dim_light              "$SROM_CLL"
    srom_fw srom250_fw_sclowest_l       color/system_surface_container_lowest_light 0xFFFFFFFF
    srom_fw srom250_fw_sclow_l          color/system_surface_container_low_light    "$SROM_CLL"
    srom_fw srom250_fw_sc_l             color/system_surface_container_light        "$SROM_CLL"
    srom_fw srom250_fw_schigh_l         color/system_surface_container_high_light   "$SROM_CHL"
    srom_fw srom250_fw_schighest_l      color/system_surface_container_highest_light "$SROM_CHL"
    srom_fw srom250_fw_svariant_l       color/system_surface_variant_light          "$SROM_CLL"
    srom_fw srom250_fw_on_surface_l     color/system_on_surface_light               "$SROM_ONL"
    srom_fw srom250_fw_on_bg_l          color/system_on_background_light            "$SROM_ONL"
    srom_fw srom250_fw_on_svar_l        color/system_on_surface_variant_light       "$SROM_OVL"
    srom_fw srom250_fw_outline_l        color/system_outline_light                  "$SROM_OUTL"
    srom_fw srom250_fw_outline_var_l    color/system_outline_variant_light          "$SROM_OUTL"

    # Dark scheme
    srom_fw srom250_fw_primary_d        color/system_primary_dark                   "$SROM_PD"
    srom_fw srom250_fw_on_primary_d     color/system_on_primary_dark                "$SROM_OPD"
    srom_fw srom250_fw_pcont_d          color/system_primary_container_dark         "$SROM_CHD"
    srom_fw srom250_fw_on_pcont_d       color/system_on_primary_container_dark      "$SROM_OND"
    srom_fw srom250_fw_secondary_d      color/system_secondary_dark                 "$SROM_SD"
    srom_fw srom250_fw_scont_d          color/system_secondary_container_dark       "$SROM_CLD"
    srom_fw srom250_fw_on_scont_d       color/system_on_secondary_container_dark    "$SROM_OND"
    srom_fw srom250_fw_tertiary_d       color/system_tertiary_dark                  "$SROM_TD"
    srom_fw srom250_fw_tcont_d          color/system_tertiary_container_dark        "$SROM_CLD"
    srom_fw srom250_fw_on_tcont_d       color/system_on_tertiary_container_dark     "$SROM_OND"
    srom_fw srom250_fw_bg_d             color/system_background_dark                "$SROM_BGD"
    srom_fw srom250_fw_surface_d        color/system_surface_dark                   "$SROM_SURD"
    srom_fw srom250_fw_sbright_d        color/system_surface_bright_dark            "$SROM_CHD"
    srom_fw srom250_fw_sdim_d           color/system_surface_dim_dark               "$SROM_BGD"
    srom_fw srom250_fw_sclowest_d       color/system_surface_container_lowest_dark  "$SROM_BGD"
    srom_fw srom250_fw_sclow_d          color/system_surface_container_low_dark     "$SROM_CLD"
    srom_fw srom250_fw_sc_d             color/system_surface_container_dark         "$SROM_CLD"
    srom_fw srom250_fw_schigh_d         color/system_surface_container_high_dark    "$SROM_CHD"
    srom_fw srom250_fw_schighest_d      color/system_surface_container_highest_dark "$SROM_CHD"
    srom_fw srom250_fw_svariant_d       color/system_surface_variant_dark           "$SROM_CHD"
    srom_fw srom250_fw_on_surface_d     color/system_on_surface_dark                "$SROM_OND"
    srom_fw srom250_fw_on_bg_d          color/system_on_background_dark             "$SROM_OND"
    srom_fw srom250_fw_on_svar_d        color/system_on_surface_variant_dark        "$SROM_OVD"
    srom_fw srom250_fw_outline_d        color/system_outline_dark                   "$SROM_OVD"
    srom_fw srom250_fw_outline_var_d    color/system_outline_variant_dark           "$SROM_OUTD"
}

# --- SystemUI shade/surface accents --------------------------------------
srom_pack_systemui() {
    srom_pack_prepare
    if srom_pack_disabled systemui; then
        srom_disable_prefix srom250_sysui
        srom_log "pack systemui disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: SystemUI surfaces"
    # Dark-only scrim (the light shade uses a separate stock scrim).
    srom_sysui srom250_sysui_shade color/shade_scrim_background_dark 0xE60E1520
}

# --- Notification cards ---------------------------------------------------
srom_pack_notifications() {
    srom_pack_prepare
    if srom_pack_disabled notifications; then
        srom_disable_prefix srom250_notif
        srom_log "pack notifications disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: notification accents"
    # Ripples work on both light and dark cards, so a single alpha accent is safe.
    srom_sysui srom250_notif_ripple color/notification_ripple_tinted_color 0x330A84FF
    srom_sysui srom250_notif_focus  color/notification_focus_overlay_color  0x1F0A84FF
}

# --- Control Center -------------------------------------------------------
srom_pack_controlcenter() {
    srom_pack_prepare
    if srom_pack_disabled controlcenter; then
        srom_disable_prefix srom250_cc
        srom_log "pack controlcenter disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: Control Center"
    srom_sysui srom250_cc_ripple color/qs_tile_ripple_color 0x330A84FF
}

# --- Status bar -----------------------------------------------------------
srom_pack_statusbar() {
    srom_pack_prepare
    if srom_pack_disabled statusbar; then
        srom_disable_prefix srom250_sb
        srom_log "pack statusbar disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: status bar"
    # The clock and icons are left to the firmware light-bar controller: forcing
    # a colour breaks contrast on light surfaces. The network-speed label is a
    # literal white on this build and is the one element that needs help.
    srom_sysui srom250_sb_speed color/status_bar_network_speed_color "$SROM_P"
}

# --- Lock screen ----------------------------------------------------------
srom_pack_lockscreen() {
    srom_pack_prepare
    if srom_pack_disabled lockscreen; then
        srom_disable_prefix srom250_lock
        srom_log "pack lockscreen disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: lock screen accents"
    srom_sysui srom250_lock_shadow  color/keyguard_shadow_color                            0x66000000
    srom_sysui srom250_lock_uswitch color/keyguard_user_switcher_background_gradient_color 0xB30E1520
    srom_sysui srom250_lock_bouncer color/bouncer_password_focus_color                     "$SROM_P"
    srom_sysui srom250_lock_avatar  color/kg_user_switcher_avatar_icon_color               0xFFF2F7FF
}

# --- Volume panel ---------------------------------------------------------
srom_pack_volume() {
    srom_pack_prepare
    if srom_pack_disabled volume; then
        srom_disable_prefix srom250_vol
        srom_log "pack volume disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: volume panel"
    srom_sysui srom250_vol_bg    color/volume_dialog_background_color             0xE61A2433
    srom_sysui srom250_vol_bgblur color/volume_dialog_background_color_above_blur  0xE61A2433
}

# --- Power menu -----------------------------------------------------------
srom_pack_power() {
    srom_pack_prepare
    if srom_pack_disabled power; then
        srom_disable_prefix srom250_pwr
        srom_log "pack power disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: power menu"
    srom_sysui srom250_pwr_grid  color/global_actions_grid_background  0xFF1A2433
    srom_sysui srom250_pwr_lite  color/global_actions_lite_background  0xFF0E1520
    srom_sysui srom250_pwr_text  color/global_actions_shutdown_ui_text 0xFFF2F7FF
}

# --- Battery --------------------------------------------------------------
srom_pack_battery() {
    srom_pack_prepare
    if srom_pack_disabled battery; then
        srom_disable_prefix srom250_bat
        srom_log "pack battery disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: battery"
    srom_sysui srom250_bat_saver color/batterymeter_saver_color "$SROM_OK"
}

# --- Brightness -----------------------------------------------------------
srom_pack_brightness() {
    srom_pack_prepare
    if srom_pack_disabled brightness; then
        srom_disable_prefix srom250_bri
        srom_log "pack brightness disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: brightness slider"
    srom_sysui srom250_bri_overlay color/brightness_slider_overlay_color "$SROM_P"
}

# --- Navigation bar -------------------------------------------------------
srom_pack_navbar() {
    srom_pack_prepare
    if srom_pack_disabled navbar; then
        srom_disable_prefix srom250_nav
        srom_log "pack navbar disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: navigation bar"
    # Names describe the colour of the handle, not the theme it is used in:
    # the *_dark_color is drawn on light surfaces and vice versa. v2.4.1 had
    # these the wrong way round, which made the handle vanish in light mode.
    srom_sysui srom250_nav_handle_dark  color/navigation_bar_home_handle_dark_color  0x990E1520
    srom_sysui srom250_nav_handle_light color/navigation_bar_home_handle_light_color 0xE6F2F7FF
}

# --- System dialogs / credential UI --------------------------------------
srom_pack_dialogs() {
    srom_pack_prepare
    if srom_pack_disabled dialogs; then
        srom_disable_prefix srom250_dlg
        srom_log "pack dialogs disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: system dialogs"
    srom_sysui srom250_dlg_accent_l   color/sud_color_accent_light                        "$SROM_P"
    srom_sysui srom250_dlg_accent_d   color/sud_color_accent_dark                         "$SROM_PD"
    srom_sysui srom250_dlg_bg_l       color/sud_glif_background_color_light               "$SROM_SURL"
    srom_sysui srom250_dlg_bg_d       color/sud_glif_background_color_dark                "$SROM_SURD"
    srom_sysui srom250_dlg_v3bg_l     color/sud_glif_v3_dialog_background_color_light     "$SROM_SURL"
    srom_sysui srom250_dlg_v3bg_d     color/sud_glif_v3_dialog_background_color_dark      "$SROM_SURD"
    srom_sysui srom250_dlg_win_l      color/sud_glif_window_bg_light_color                "$SROM_SURL"
    srom_sysui srom250_dlg_win_d      color/sud_glif_window_bg_dark_color                 "$SROM_SURD"
}

# ALL-IN-ONE convenience entry point.
srom_pack_all() {
    srom_pack_palette
    srom_pack_systemui
    srom_pack_notifications
    srom_pack_lockscreen
    srom_pack_statusbar
    srom_pack_controlcenter
    srom_pack_battery
    srom_pack_volume
    srom_pack_power
    srom_pack_brightness
    srom_pack_navbar
    srom_pack_dialogs
}
