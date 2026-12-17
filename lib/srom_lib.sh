#!/system/bin/sh
# shellcheck shell=sh disable=SC3043,SC2034,SC2046
# ==========================================================================
# SmoothROM v3.x "Liquid Glass Pro" shared runtime library.
#
# Recolors existing framework and SystemUI resources with runtime resource
# overlays (RRO via `cmd overlay`). Colour tints only: this firmware's
# `cmd overlay fabricate` rejects every encoded type below 16 ("dataType is
# out of range of [16, 31]"), so TYPE_DIMENSION (0x05) overrides cannot be
# fabricated at runtime. The pack names are descriptive labels for groups of
# colour tints; this library does not add new SystemUI features, animations,
# or hardware effects.
#
# All operations are systemless: runtime overlays plus a small number of
# Secure Settings writes that are backed up before being changed.
# Nothing in /system, /vendor or /product is ever written or remounted.
# ==========================================================================

# Overlay namespace version: srom300_* is the v3 overlay prefix contract.
SROM_VERSION="3.0.0"
SROM_STATE_DIR="${SROM_STATE_DIR:-/data/adb/smoothrom}"
SROM_SDCARD="${SROM_SDCARD:-/sdcard}"
SROM_LOCK_DIR="${SROM_LOCK_DIR:-/data/local/tmp}"
SROM_RESOURCE_CACHE="${SROM_RESOURCE_CACHE:-/data/resource-cache}"
SROM_LOG_MAX=${SROM_LOG_MAX:-262144}
SROM_LOG_FILE=${SROM_LOG_FILE:-/cache/smoothrom_v300.log}
SROM_CHANGED=${SROM_CHANGED:-0}

# --------------------------------------------------------------------------
# Logging (size-capped, one rotation)
# --------------------------------------------------------------------------
srom_log() {
    case "${SROM_LOG_FILE:-}" in ''|/dev/null) return 0 ;; esac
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
    SROM_LOCK=$SROM_LOCK_DIR/srom300_"$_key".pid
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
    # KernelSU can exec service.sh before system_server serves the overlay
    # service; wait (up to ~60s) instead of skipping the whole run.
    _oi_try=0
    while ! cmd overlay list >/dev/null 2>&1; do
        _oi_try=$((_oi_try + 1))
        if [ "$_oi_try" -ge 30 ]; then
            srom_log "overlay service unavailable - skipping"
            unset _oi_try
            return 1
        fi
        sleep 2
    done
    unset _oi_try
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
    _re_pkg=$1
    _re_res=$2
    srom_lookup_probe
    if [ "${SROM_LOOKUP_OK:-1}" = "1" ]; then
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
srom_enable_id() {
    if [ "${SMOOTHROM_SDK36:-0}" = "1" ]; then
        cmd overlay enable --user 0 "$1" 2>/dev/null || \
        cmd overlay enable "$1" 2>/dev/null
    else
        cmd overlay enable "$1" 2>/dev/null
    fi
}

srom_enable() {
    srom_enable_id "com.android.shell:$1"
    case " ${SROM_ENABLED_NAMES:-} " in
        *" $1 "*) ;;
        *) SROM_ENABLED_NAMES="${SROM_ENABLED_NAMES:-} $1" ;;
    esac
}

srom_cleanup() {
    cmd overlay disable "com.android.shell:$1" 2>/dev/null || true
    for _rc in "$SROM_RESOURCE_CACHE/com.android.shell-$1"-* \
               "$SROM_RESOURCE_CACHE/data@resource-cache@com.android.shell-$1"-*; do
        [ -e "$_rc" ] && rm -f "$_rc" 2>/dev/null
    done
    unset _rc
    if [ -n "${SROM_ENABLED_NAMES:-}" ]; then
        _cn_new=""
        for _cn in $SROM_ENABLED_NAMES; do
            [ "$_cn" = "$1" ] || _cn_new="$_cn_new $_cn"
        done
        SROM_ENABLED_NAMES="$_cn_new"
        unset _cn _cn_new
    fi
}

# Cache the enabled overlay names once per run. `cmd overlay list` is an
# expensive binder round-trip; packs check dozens of overlays per boot.
srom_overlay_cache_init() {
    [ "${SROM_OVERLAY_CACHE_READY:-0}" = "1" ] && return 0
    SROM_ENABLED_NAMES=$(cmd overlay list 2>/dev/null \
        | sed -n 's/^\[x\][[:space:]]*com\.android\.shell:\([^[:space:]]*\).*/\1/p' \
        | tr '\n' ' ')
    SROM_ENABLED_NAMES=" $SROM_ENABLED_NAMES"
    SROM_OVERLAY_CACHE_READY=1
    export SROM_ENABLED_NAMES SROM_OVERLAY_CACHE_READY
}

# True when overlay <name> is enabled and the effective value of target
# package <pkg>:<res> already equals <want> (case-insensitive ARGB compare).
srom_is_good() {
    _ig_n=$1; _ig_res=$2; _ig_pkg=$3; _ig_want=$4
    _ig_res=${_ig_res#*:}
    _ig_want=${_ig_want#0x}
    srom_overlay_cache_init
    case " $SROM_ENABLED_NAMES " in
        *" $_ig_n "*) ;;
        *) return 1 ;;
    esac
    case "$_ig_res" in
        *:*) ;;
        *) _ig_res="$_ig_pkg:$_ig_res" ;;
    esac
    _ig_cur=$(cmd overlay lookup "$_ig_pkg" "$_ig_res" 2>/dev/null)
    case "$_ig_cur" in *"$_ig_want"*) return 0 ;; esac
    _ig_want=$(printf '%s' "$_ig_want" | tr 'A-Z' 'a-z')
    _ig_cur=$(printf '%s' "$_ig_cur" | tr 'A-Z' 'a-z')
    case "$_ig_cur" in *"$_ig_want"*) return 0 ;; *) return 1 ;; esac
}

# Fabricate a colour resource. <pkg> target, <res> simple name (color/foo).
# Type 0x1c = TYPE_INT_COLOR_ARGB8.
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
# Design system: eight selectable Liquid Glass Pro palettes
# --------------------------------------------------------------------------
# Select with STYLE=<name> in /data/adb/smoothrom/style.conf (or export
# SROM_STYLE).  ios | crystal | frosted | neon | aqua | minimal | aurora | sunrise
#
# Glass surface values use alpha < 0xFF for translucency.
# Backgrounds: 0xE6-0xF5 (90-96% opaque) for legibility over wallpapers.
# Surfaces:    0xE0-0xF0 (88-94% opaque) for subtle glass depth.
# Cards:       0xE8-0xF2 (91-95% opaque) for readable content.
# Scrims:      0x40-0x80 (25-50% opaque) for backdrop dimming.
# Glass borders: 0x20-0x60 (12-37% opaque) for subtle borders.

srom_style_load() {
    _sl=${SROM_STYLE:-}
    if [ -z "$_sl" ] && [ -f "$SROM_STATE_DIR/style.conf" ]; then
        _sl=$(sed -n 's/^[[:space:]]*STYLE[[:space:]]*=[[:space:]]*//p' \
            "$SROM_STATE_DIR/style.conf" 2>/dev/null | head -n 1 | tr -d ' \r')
    fi
    case "$_sl" in
        ios|crystal|frosted|neon|aqua|minimal|aurora|sunrise) ;;
        *) _sl=ios ;;
    esac
    SROM_STYLE=$_sl
    export SROM_STYLE
    srom_palette_values "$_sl"
    unset _sl
}

# Set the palette globals. All values are opaque or semi-transparent ARGB.
srom_palette_values() {
    case "$1" in
    ios)
        # --- iOS Liquid Glass Pro: signature iOS blue, near-white foregrounds ---
        SROM_P=0xFF0A6FD6; SROM_PD=0xFF4AA3FF; SROM_OPD=0xFF001A33
        SROM_S=0xFF2F6FB5; SROM_SD=0xFF6DB3F2
        SROM_T=0xFF5E5CE6; SROM_TD=0xFFA6A5FF
        SROM_OK=0xFF30D158
        SROM_WARN=0xFFFF9F0A; SROM_CRIT=0xFFFF3B30
        SROM_BGL=0xFFF5F8FF; SROM_BGD=0xFF0E1520
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF121B28
        SROM_GLSL=0xE6FFFFFF; SROM_GLSD=0x80121B28
        SROM_GLS2L=0xD9FFFFFF; SROM_GLS2D=0x66121B28
        SROM_CLL=0xFFF7FAFF; SROM_CLD=0xFF18222F
        SROM_CHL=0xFFE6EEFB; SROM_CHD=0xFF1F2C3E
        SROM_ONL=0xFF0E1520; SROM_OND=0xFFF2F7FF
        SROM_OVL=0xFF46566B; SROM_OVD=0xFFB9C7D9
        SROM_OUTL=0xFFC3D0E2; SROM_OUTD=0xFF33465E
        SROM_GDL=0x33000000; SROM_GDD=0x33FFFFFF
        SROM_SCL=0x40000000; SROM_SCD=0x80000000
        SROM_SLIDER_L=0xFF0A6FD6; SROM_SLIDER_D=0xFF4AA3FF
        SROM_ISLAND_BG=0xE60E1520; SROM_ISLAND_BG_D=0xE60E1520
        SROM_EDGE_LIGHT=0xFF0A6FD6; SROM_EDGE_LIGHT_D=0xFF4AA3FF
        SROM_CHARGING_GLOW=0xFF30D158; SROM_CHARGING_GLOW_D=0xFF30D158
        SROM_LIVE_BG=0xE60E1520; SROM_LIVE_BG_D=0xE60E1520
        ;;
    crystal)
        SROM_P=0xFF1F7AE0; SROM_PD=0xFF6FB8FF; SROM_OPD=0xFF001A33
        SROM_S=0xFF4B7FB8; SROM_SD=0xFF9CC8F0
        SROM_T=0xFF7A6CF0; SROM_TD=0xFFC0B8FF
        SROM_OK=0xFF34C759
        SROM_WARN=0xFFF5A623; SROM_CRIT=0xFFFF453A
        SROM_BGL=0xFFF8FBFF; SROM_BGD=0xFF0A1018
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF101A26
        SROM_GLSL=0xE6FFFFFF; SROM_GLSD=0x80101A28
        SROM_GLS2L=0xD9FFFFFF; SROM_GLS2D=0x66101A28
        SROM_CLL=0xFFF2F8FF; SROM_CLD=0xFF16202D
        SROM_CHL=0xFFE4F0FF; SROM_CHD=0xFF1D2A3A
        SROM_ONL=0xFF0B1420; SROM_OND=0xFFF5FAFF
        SROM_OVL=0xFF4A5A70; SROM_OVD=0xFFB6C6D9
        SROM_OUTL=0xFFC9D8EA; SROM_OUTD=0xFF33465C
        SROM_GDL=0x33000000; SROM_GDD=0x33FFFFFF
        SROM_SCL=0x40000000; SROM_SCD=0x80000000
        SROM_SLIDER_L=0xFF1F7AE0; SROM_SLIDER_D=0xFF6FB8FF
        SROM_ISLAND_BG=0xE60A1018; SROM_ISLAND_BG_D=0xE60A1018
        SROM_EDGE_LIGHT=0xFF1F7AE0; SROM_EDGE_LIGHT_D=0xFF6FB8FF
        SROM_CHARGING_GLOW=0xFF34C759; SROM_CHARGING_GLOW_D=0xFF34C759
        SROM_LIVE_BG=0xE60A1018; SROM_LIVE_BG_D=0xE60A1018
        ;;
    frosted)
        SROM_P=0xFF4A6E96; SROM_PD=0xFF8FB4D9; SROM_OPD=0xFF0A1A2A
        SROM_S=0xFF5E7C99; SROM_SD=0xFF9DB9D4
        SROM_T=0xFF6B7F8F; SROM_TD=0xFFB0C2D0
        SROM_OK=0xFF4CAF50
        SROM_WARN=0xFFFFB74D; SROM_CRIT=0xFFEF5350
        SROM_BGL=0xFFF2F5F9; SROM_BGD=0xFF12171D
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF1A2027
        SROM_GLSL=0xE6FFFFFF; SROM_GLSD=0x801A2028
        SROM_GLS2L=0xD9FFFFFF; SROM_GLS2D=0x661A2028
        SROM_CLL=0xFFEEF2F7; SROM_CLD=0xFF20272F
        SROM_CHL=0xFFE2E9F1; SROM_CHD=0xFF28313B
        SROM_ONL=0xFF171D24; SROM_OND=0xFFEDF3F9
        SROM_OVL=0xFF55616D; SROM_OVD=0xFFB3C0CC
        SROM_OUTL=0xFFC6D0DA; SROM_OUTD=0xFF3A4652
        SROM_GDL=0x33000000; SROM_GDD=0x33FFFFFF
        SROM_SCL=0x40000000; SROM_SCD=0x80000000
        SROM_SLIDER_L=0xFF4A6E96; SROM_SLIDER_D=0xFF8FB4D9
        SROM_ISLAND_BG=0xE612171D; SROM_ISLAND_BG_D=0xE612171D
        SROM_EDGE_LIGHT=0xFF4A6E96; SROM_EDGE_LIGHT_D=0xFF8FB4D9
        SROM_CHARGING_GLOW=0xFF4CAF50; SROM_CHARGING_GLOW_D=0xFF4CAF50
        SROM_LIVE_BG=0xE612171D; SROM_LIVE_BG_D=0xE612171D
        ;;
    neon)
        SROM_P=0xFF0088A8; SROM_PD=0xFF22E6FF; SROM_OPD=0xFF001A1F
        SROM_S=0xFF7B3FE4; SROM_SD=0xFFC08CFF
        SROM_T=0xFF00A896; SROM_TD=0xFF33FFD6
        SROM_OK=0xFF39FF88
        SROM_WARN=0xFFFFEB3B; SROM_CRIT=0xFFFF1744
        SROM_BGL=0xFFF3F4FA; SROM_BGD=0xFF07070C
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF12121C
        SROM_GLSL=0xE6FFFFFF; SROM_GLSD=0x8012121C
        SROM_GLS2L=0xD9FFFFFF; SROM_GLS2D=0x6612121C
        SROM_CLL=0xFFE8EBF5; SROM_CLD=0xFF181826
        SROM_CHL=0xFFDCE0EF; SROM_CHD=0xFF202032
        SROM_ONL=0xFF0B0B12; SROM_OND=0xFFEAF6FF
        SROM_OVL=0xFF4C4C63; SROM_OVD=0xFFB4B4CC
        SROM_OUTL=0xFFC5C5D8; SROM_OUTD=0xFF35354C
        SROM_GDL=0x33000000; SROM_GDD=0x33FFFFFF
        SROM_SCL=0x40000000; SROM_SCD=0x80000000
        SROM_SLIDER_L=0xFF0088A8; SROM_SLIDER_D=0xFF22E6FF
        SROM_ISLAND_BG=0xE607070C; SROM_ISLAND_BG_D=0xE607070C
        SROM_EDGE_LIGHT=0xFF0088A8; SROM_EDGE_LIGHT_D=0xFF22E6FF
        SROM_CHARGING_GLOW=0xFF39FF88; SROM_CHARGING_GLOW_D=0xFF39FF88
        SROM_LIVE_BG=0xE607070C; SROM_LIVE_BG_D=0xE607070C
        ;;
    aqua)
        SROM_P=0xFF0087A8; SROM_PD=0xFF4FD8E8; SROM_OPD=0xFF00202A
        SROM_S=0xFF1E7FB8; SROM_SD=0xFF7FD4F0
        SROM_T=0xFF0FA3B1; SROM_TD=0xFF6FF0E6
        SROM_OK=0xFF2ED47A
        SROM_WARN=0xFFFFF176; SROM_CRIT=0xFFE53935
        SROM_BGL=0xFFEFFBFD; SROM_BGD=0xFF06222B
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF0B2C36
        SROM_GLSL=0xE6FFFFFF; SROM_GLSD=0x800B2C36
        SROM_GLS2L=0xD9FFFFFF; SROM_GLS2D=0x660B2C36
        SROM_CLL=0xFFE7F7FA; SROM_CLD=0xFF10323D
        SROM_CHL=0xFFD6F0F5; SROM_CHD=0xFF163D4A
        SROM_ONL=0xFF052029; SROM_OND=0xFFEAFBFF
        SROM_OVL=0xFF3F6672; SROM_OVD=0xFFA9D3DC
        SROM_OUTL=0xFFB8D8DF; SROM_OUTD=0xFF2A5563
        SROM_GDL=0x33000000; SROM_GDD=0x33FFFFFF
        SROM_SCL=0x40000000; SROM_SCD=0x80000000
        SROM_SLIDER_L=0xFF0087A8; SROM_SLIDER_D=0xFF4FD8E8
        SROM_ISLAND_BG=0xE606222B; SROM_ISLAND_BG_D=0xE606222B
        SROM_EDGE_LIGHT=0xFF0087A8; SROM_EDGE_LIGHT_D=0xFF4FD8E8
        SROM_CHARGING_GLOW=0xFF2ED47A; SROM_CHARGING_GLOW_D=0xFF2ED47A
        SROM_LIVE_BG=0xE606222B; SROM_LIVE_BG_D=0xE606222B
        ;;
    minimal)
        SROM_P=0xFF1A1A1A; SROM_PD=0xFFF2F2F2; SROM_OPD=0xFF000000
        SROM_S=0xFF4D4D4D; SROM_SD=0xFFC9C9C9
        SROM_T=0xFF8A6D1F; SROM_TD=0xFFE8C766
        SROM_OK=0xFF2E7D32
        SROM_WARN=0xFFFFC107; SROM_CRIT=0xFFD32F2F
        SROM_BGL=0xFFFAFAFA; SROM_BGD=0xFF0A0A0A
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF131313
        SROM_GLSL=0xE6FFFFFF; SROM_GLSD=0x80131313
        SROM_GLS2L=0xD9FFFFFF; SROM_GLS2D=0x66131313
        SROM_CLL=0xFFF4F4F4; SROM_CLD=0xFF1A1A1A
        SROM_CHL=0xFFE9E9E9; SROM_CHD=0xFF232323
        SROM_ONL=0xFF111111; SROM_OND=0xFFF5F5F5
        SROM_OVL=0xFF5A5A5A; SROM_OVD=0xFFBDBDBD
        SROM_OUTL=0xFFCFCFCF; SROM_OUTD=0xFF383838
        SROM_GDL=0x33000000; SROM_GDD=0x33FFFFFF
        SROM_SCL=0x40000000; SROM_SCD=0x80000000
        SROM_SLIDER_L=0xFF1A1A1A; SROM_SLIDER_D=0xFFF2F2F2
        SROM_ISLAND_BG=0xE60A0A0A; SROM_ISLAND_BG_D=0xE60A0A0A
        SROM_EDGE_LIGHT=0xFF1A1A1A; SROM_EDGE_LIGHT_D=0xFFF2F2F2
        SROM_CHARGING_GLOW=0xFF2E7D32; SROM_CHARGING_GLOW_D=0xFF2E7D32
        SROM_LIVE_BG=0xE60A0A0A; SROM_LIVE_BG_D=0xE60A0A0A
        ;;
    aurora)
        SROM_P=0xFF5B4BD6; SROM_PD=0xFF9C8CFF; SROM_OPD=0xFF0E0A2A
        SROM_S=0xFF008FB3; SROM_SD=0xFF4FD8F0
        SROM_T=0xFF8A3FB8; SROM_TD=0xFFC98CFF
        SROM_OK=0xFF30D158
        SROM_WARN=0xFFFFD54F; SROM_CRIT=0xFFE91E63
        SROM_BGL=0xFFF5F2FF; SROM_BGD=0xFF0B0A18
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF141227
        SROM_GLSL=0xE6FFFFFF; SROM_GLSD=0x80141228
        SROM_GLS2L=0xD9FFFFFF; SROM_GLS2D=0x66141228
        SROM_CLL=0xFFEFEAFE; SROM_CLD=0xFF1B1834
        SROM_CHL=0xFFE3DCFB; SROM_CHD=0xFF241F45
        SROM_ONL=0xFF100E1F; SROM_OND=0xFFF0EDFF
        SROM_OVL=0xFF524C6E; SROM_OVD=0xFFBBB4DC
        SROM_OUTL=0xFFCDC5E8; SROM_OUTD=0xFF3A3458
        SROM_GDL=0x33000000; SROM_GDD=0x33FFFFFF
        SROM_SCL=0x40000000; SROM_SCD=0x80000000
        SROM_SLIDER_L=0xFF5B4BD6; SROM_SLIDER_D=0xFF9C8CFF
        SROM_ISLAND_BG=0xE60B0A18; SROM_ISLAND_BG_D=0xE60B0A18
        SROM_EDGE_LIGHT=0xFF5B4BD6; SROM_EDGE_LIGHT_D=0xFF9C8CFF
        SROM_CHARGING_GLOW=0xFF30D158; SROM_CHARGING_GLOW_D=0xFF30D158
        SROM_LIVE_BG=0xE60B0A18; SROM_LIVE_BG_D=0xE60B0A18
        ;;
    sunrise)
        # --- Sunrise: warm coral/gold gradient ---
        SROM_P=0xFFFF6B35; SROM_PD=0xFFFFAB40; SROM_OPD=0xFF1A0A00
        SROM_S=0xFFFF8E72; SROM_SD=0xFFFFC48C
        SROM_T=0xFF6FCF97; SROM_TD=0xFF8FFFC4
        SROM_OK=0xFF4CAF50
        SROM_WARN=0xFFFFC107; SROM_CRIT=0xFFD32F2F
        SROM_BGL=0xFFFFF3E0; SROM_BGD=0xFF1A0F08
        SROM_SURL=0xFFFFFFFF; SROM_SURD=0xFF1A1208
        SROM_GLSL=0xE6FFFFFF; SROM_GLSD=0x801A1208
        SROM_GLS2L=0xD9FFFFFF; SROM_GLS2D=0x661A1208
        SROM_CLL=0xFFFFF8E8; SROM_CLD=0xFF1F140A
        SROM_CHL=0xFFFFF0D8; SROM_CHD=0xFF1A1008
        SROM_ONL=0xFF1A0F08; SROM_OND=0xFFFFF8E8
        SROM_OVL=0xFF8B6D4A; SROM_OVD=0xFFD4B88C
        SROM_OUTL=0xFFF0D8B8; SROM_OUTD=0xFF4A3A20
        SROM_GDL=0x33000000; SROM_GDD=0x33FFFFFF
        SROM_SCL=0x40000000; SROM_SCD=0x80000000
        SROM_SLIDER_L=0xFFFF6B35; SROM_SLIDER_D=0xFFFFAB40
        SROM_ISLAND_BG=0xE61A0F08; SROM_ISLAND_BG_D=0xE61A0F08
        SROM_EDGE_LIGHT=0xFFFF6B35; SROM_EDGE_LIGHT_D=0xFFFFAB40
        SROM_CHARGING_GLOW=0xFF4CAF50; SROM_CHARGING_GLOW_D=0xFF4CAF50
        SROM_LIVE_BG=0xE61A0F08; SROM_LIVE_BG_D=0xE61A0F08
        ;;
    esac
}

# --------------------------------------------------------------------------
# Dynamic palette neutralization / restoration
# --------------------------------------------------------------------------
# Record an enabled dynamic-palette overlay before disabling it. The marker
# file lets uninstall (and palette opt-out) restore only the overlays that
# were enabled before SmoothROM changed them.
srom_dynamic_backup() {
    _db_dir="$SROM_STATE_DIR/backup"
    mkdir -p "$_db_dir" 2>/dev/null || return 1
    _db_f="$_db_dir/dynamic.$1"
    [ -f "$_db_f" ] && { unset _db_dir _db_f; return 0; }
    printf 'enabled\n' > "$_db_f" 2>/dev/null || { unset _db_dir _db_f; return 1; }
    unset _db_dir _db_f
    return 0
}

srom_restore_dynamic_palette() {
    _rd_dir="$SROM_STATE_DIR/backup"
    [ -d "$_rd_dir" ] || { unset _rd_dir; return 0; }
    for _rd_f in "$_rd_dir"/dynamic.*; do
        [ -f "$_rd_f" ] || continue
        _rd_id=${_rd_f##*/dynamic.}
        if srom_enable_id "$_rd_id"; then
            rm -f "$_rd_f" 2>/dev/null || true
            SROM_CHANGED=1
            srom_log "restored dynamic palette: $_rd_id"
        else
            srom_log "failed to restore dynamic palette $_rd_id (state kept)"
        fi
    done
    unset _rd_dir _rd_f _rd_id
}

srom_fix_dynamic_palette() {
    _ts=$(settings get secure theme_customization_overlay_packages 2>/dev/null || echo "")
    case "$_ts" in
        *home_wallpaper*)
            if srom_setting_backup srom300_theme theme_customization_overlay_packages; then
                if settings put secure theme_customization_overlay_packages '{}' 2>/dev/null; then
                    SROM_CHANGED=1
                    srom_log "cleared wallpaper-derived colour source (backup kept)"
                else
                    srom_log "failed to clear wallpaper-derived colour source"
                fi
            else
                srom_log "skip clearing colour source (backup failed)"
            fi
            ;;
    esac
    for _d in com.android.systemui:neutral com.android.systemui:accent com.android.systemui:dynamic \
              android:neutral android:accent android:dynamic; do
        if cmd overlay list 2>/dev/null | grep -q "^\[x\] $_d"; then
            if srom_dynamic_backup "$_d"; then
                if cmd overlay disable "$_d" 2>/dev/null; then
                    SROM_CHANGED=1
                    srom_log "disabled dynamic palette: $_d"
                else
                    srom_log "failed to disable dynamic palette: $_d"
                fi
            else
                srom_log "skip disabling $_d (state backup failed)"
            fi
        fi
    done
    unset _ts _d
}

# --------------------------------------------------------------------------
# Legacy overlay cleanup
# --------------------------------------------------------------------------
srom_cleanup_legacy() {
    # Pack functions all call srom_pack_prepare; scan the overlay table once.
    [ "${SROM_LEGACY_CLEANED:-0}" = "1" ] && return 0
    srom_overlay_cache_init
    for _lp in srom240_ srom241_ srom250_ srom270_ srom280_ srom290_ ios_glass_ sysui_glass_; do
        case " $SROM_ENABLED_NAMES " in
        *" $_lp"*)
            srom_disable_prefix "$_lp"
            SROM_CHANGED=1
            srom_log "disabled superseded overlay prefix $_lp (v3.0.0 owns the palette)"
            ;;
        esac
    done
    SROM_LEGACY_CLEANED=1
    unset _lp
}

srom_disable_prefix() {
    _pfx=$1
    _removed=0
    # Android 15's `cmd overlay list` marks enabled overlays `[x]`, disabled
    # overlays `[ ]` or `---`, depending on idmap state. Match all three.
    for _n in $(cmd overlay list 2>/dev/null \
            | sed -n \
                -e "s/^\[x\][[:space:]]*com\.android\.shell:\(${_pfx}[^ ]*\).*/\1/p" \
                -e "s/^\[ \][[:space:]]*com\.android\.shell:\(${_pfx}[^ ]*\).*/\1/p" \
                -e "s/^---[[:space:]]*com\.android\.shell:\(${_pfx}[^ ]*\).*/\1/p"); do
        [ -n "$_n" ] || continue
        srom_cleanup "$_n"
        srom_log "removed $_n"
        _removed=1
    done
    [ "$_removed" = "1" ] && SROM_CHANGED=1
    unset _pfx _n _removed
}

# Return the overlay prefix for the current version (e.g. srom300).
srom_prefix() {
    printf 'srom%s' "${SROM_VERSION:-3.0.0}" | tr -d '.'
}

# --------------------------------------------------------------------------
# SystemUI restart helpers
# --------------------------------------------------------------------------
# Fail-safe: a bad overlay can make SystemUI crash after every restart. Track
# actual restarts in a small timestamp file and stop killing SystemUI once the
# budget is exhausted. Touching $MODDIR/disable tells KernelSU to skip the
# module on the next boot; remove that file after fixing the issue.
srom_sysui_guard_prune() {
    _sgp_file=$1
    _sgp_now=$2
    _sgp_window=$3
    [ -f "$_sgp_file" ] || { unset _sgp_file _sgp_now _sgp_window; return 0; }
    _sgp_tmp="${_sgp_file}.$$"
    awk -v now="$_sgp_now" -v window="$_sgp_window" \
        '/^[0-9]+$/ { if ($1 + window >= now) print $1 }' \
        "$_sgp_file" > "$_sgp_tmp" 2>/dev/null || : > "$_sgp_tmp"
    mv "$_sgp_tmp" "$_sgp_file" 2>/dev/null || {
        rm -f "$_sgp_tmp" 2>/dev/null || true
        : > "$_sgp_file" 2>/dev/null || true
    }
    unset _sgp_file _sgp_now _sgp_window _sgp_tmp
}

srom_sysui_guard_count() {
    _sgc_file=${SROM_SYSUI_GUARD_FILE:-${SROM_SYSIUI_GUARD_FILE:-$SROM_STATE_DIR/sysui-restarts}}
    _sgc_now=$(date +%s 2>/dev/null || echo 0)
    case "$_sgc_now" in ''|*[!0-9]*) _sgc_now=0 ;; esac
    _sgc_window=${SROM_SYSUI_RESTART_WINDOW:-${SROM_SYSIUI_RESTART_WINDOW:-600}}
    case "$_sgc_window" in ''|*[!0-9]*|0) _sgc_window=600 ;; esac
    srom_sysui_guard_prune "$_sgc_file" "$_sgc_now" "$_sgc_window"
    _sgc_count=0
    if [ -f "$_sgc_file" ]; then
        _sgc_count=$(wc -l < "$_sgc_file" 2>/dev/null | tr -d ' ')
        case "$_sgc_count" in ''|*[!0-9]*) _sgc_count=0 ;; esac
    fi
    printf '%s\n' "$_sgc_count"
    unset _sgc_file _sgc_now _sgc_window _sgc_count
}

srom_sysui_guard_blocked() {
    _sgb_max=${SROM_SYSUI_MAX_RESTARTS:-${SROM_SYSIUI_MAX_RESTARTS:-3}}
    case "$_sgb_max" in ''|*[!0-9]*|0) _sgb_max=3 ;; esac
    _sgb_window=${SROM_SYSUI_RESTART_WINDOW:-${SROM_SYSIUI_RESTART_WINDOW:-600}}
    case "$_sgb_window" in ''|*[!0-9]*|0) _sgb_window=600 ;; esac
    _sgb_count=$(srom_sysui_guard_count)
    if [ "$_sgb_count" -ge "$_sgb_max" ]; then
        _sgb_mod=${MODDIR:-}
        if [ -n "$_sgb_mod" ] && [ -d "$_sgb_mod" ] && [ ! -e "$_sgb_mod/disable" ]; then
            : > "$_sgb_mod/disable" 2>/dev/null && \
                srom_log "fail-safe: disabled module after $_sgb_count SystemUI restarts in ${_sgb_window}s"
        fi
        srom_log "SystemUI restart budget exhausted ($_sgb_count/$_sgb_max in ${_sgb_window}s) - skipping kill -9"
        unset _sgb_max _sgb_window _sgb_count _sgb_mod
        return 0
    fi
    unset _sgb_max _sgb_window _sgb_count _sgb_mod
    return 1
}

srom_sysui_guard_record() {
    _sgr_file=${SROM_SYSUI_GUARD_FILE:-${SROM_SYSIUI_GUARD_FILE:-$SROM_STATE_DIR/sysui-restarts}}
    _sgr_dir=${_sgr_file%/*}
    case "$_sgr_dir" in ''|"$_sgr_file") ;; *) mkdir -p "$_sgr_dir" 2>/dev/null || true ;; esac
    _sgr_now=$(date +%s 2>/dev/null || echo 0)
    case "$_sgr_now" in ''|*[!0-9]*) _sgr_now=0 ;; esac
    printf '%s\n' "$_sgr_now" >> "$_sgr_file" 2>/dev/null || true
    _sgr_window=${SROM_SYSUI_RESTART_WINDOW:-${SROM_SYSIUI_RESTART_WINDOW:-600}}
    case "$_sgr_window" in ''|*[!0-9]*|0) _sgr_window=600 ;; esac
    srom_sysui_guard_prune "$_sgr_file" "$_sgr_now" "$_sgr_window"
    unset _sgr_file _sgr_dir _sgr_now _sgr_window
}

srom_sysui_kill_guarded() {
    _skg_pids=$1
    _skg_reason=${2:-restart}
    [ -n "$_skg_pids" ] || { unset _skg_pids _skg_reason; return 0; }
    if srom_sysui_guard_blocked; then
        unset _skg_pids _skg_reason
        return 0
    fi
    _skg_killed=0
    for _skg_pid in $_skg_pids; do
        if kill -9 "$_skg_pid" 2>/dev/null; then
            _skg_killed=1
            srom_log "killed com.android.systemui (pid $_skg_pid): $_skg_reason"
        fi
    done
    if [ "$_skg_killed" = "1" ]; then
        srom_sysui_guard_record
    else
        srom_log "could not signal com.android.systemui: $_skg_reason"
    fi
    unset _skg_pids _skg_reason _skg_killed _skg_pid
}

srom_restart_sysui() {
    _rs_pid=$(pidof com.android.systemui 2>/dev/null || true)
    if [ -n "$_rs_pid" ]; then
        srom_sysui_kill_guarded "$_rs_pid" "restart requested"
    fi
    unset _rs_pid
}

srom_finish() {
    if [ "${SROM_CHANGED:-0}" = "1" ]; then
        _sf_pid=$(pidof com.android.systemui 2>/dev/null || true)
        if [ -n "$_sf_pid" ]; then
            srom_log "changes applied - restarting com.android.systemui (pid $_sf_pid)"
            srom_sysui_kill_guarded "$_sf_pid" "changes applied"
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
# Secure settings backup / restore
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

# Write or delete one Secure Setting. Returns the settings command status so
# callers can keep their backup when the restore could not be applied.
srom_setting_write() {
    _sw_key=$1; _sw_val=$2
    case "$_sw_val" in
        ''|null) settings delete secure "$_sw_key" 2>/dev/null ;;
        *)       settings put secure "$_sw_key" "$_sw_val" 2>/dev/null ;;
    esac
    _sw_rc=$?
    unset _sw_key _sw_val
    return $_sw_rc
}

srom_setting_restore_all() {
    _module=$1
    _dir="$SROM_STATE_DIR/backup"
    [ -d "$_dir" ] || { unset _module _dir; return 0; }
    for _f in "$_dir/$_module".*; do
        [ -f "$_f" ] || continue
        _key=${_f##*/}; _key=${_key#$_module.}
        _v=$(cat "$_f" 2>/dev/null || echo "")
        if srom_setting_write "$_key" "$_v"; then
            SROM_CHANGED=1
            rm -f "$_f" 2>/dev/null || true
            srom_log "restored secure/$_key"
        else
            srom_log "failed to restore secure/$_key (backup kept)"
        fi
    done
    unset _module _dir _f _key _v
}

# v2.4.x-v2.9.x stored their originals under srom240_theme plus
# srom240_gestures (v2.4/v2.5), srom280_gestures (v2.8), and srom290_gestures
# (v2.9). KernelSU normally runs the old uninstall hooks first, but an
# interrupted migration can leave those backups orphaned. Adopt them only when
# the current value still matches what the old module applied, so a user change
# made after the old module was removed is never overwritten.
srom_adopt_legacy_backups() {
    _ab_dir="$SROM_STATE_DIR/backup"
    [ -d "$_ab_dir" ] || { unset _ab_dir; return 0; }
    for _ab_f in "$_ab_dir"/srom240_theme.* \
                 "$_ab_dir"/srom240_gestures.* \
                 "$_ab_dir"/srom280_gestures.* \
                 "$_ab_dir"/srom290_gestures.*; do
        [ -f "$_ab_f" ] || continue
        _ab_base=${_ab_f##*/}
        case "$_ab_base" in
            srom240_theme.*)
                _ab_key=${_ab_base#srom240_theme.}
                case "$_ab_key" in
                    theme_customization_overlay_packages) _ab_expect='{}' ;;
                    *)
                        srom_log "legacy backup $_ab_base kept (unknown key, user setting preserved)"
                        continue
                        ;;
                esac
                ;;
            srom240_gestures.*|srom280_gestures.*|srom290_gestures.*)
                _ab_key=${_ab_base#*_gestures.}
                case "$_ab_key" in
                    navigation_mode) _ab_expect=2 ;;
                    *)
                        srom_log "legacy backup $_ab_base kept (unknown key, user setting preserved)"
                        continue
                        ;;
                esac
                ;;
            *) continue ;;
        esac
        _ab_cur=$(settings get secure "$_ab_key" 2>/dev/null || echo "")
        if [ "$_ab_cur" != "$_ab_expect" ]; then
            _ab_v=$(cat "$_ab_f" 2>/dev/null || echo "")
            if [ "$_ab_cur" = "$_ab_v" ]; then
                rm -f "$_ab_f" 2>/dev/null || true
                srom_log "removed redundant legacy backup $_ab_base (value already restored)"
            else
                srom_log "legacy backup $_ab_base kept (current $_ab_key='$_ab_cur' is user-owned)"
            fi
            continue
        fi
        _ab_v=$(cat "$_ab_f" 2>/dev/null || echo "")
        if srom_setting_write "$_ab_key" "$_ab_v"; then
            SROM_CHANGED=1
            rm -f "$_ab_f" 2>/dev/null || true
            srom_log "adopted orphaned legacy backup $_ab_base (restored $_ab_v)"
        else
            srom_log "failed to adopt legacy backup $_ab_base (backup kept)"
        fi
    done
    unset _ab_dir _ab_f _ab_base _ab_key _ab_expect _ab_cur _ab_v
}

# --------------------------------------------------------------------------
# User-storage asset helpers
# --------------------------------------------------------------------------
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

srom_scan_media() {
    for _f in "$@"; do
        [ -f "$_f" ] || continue
        am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE \
            -d "file://$_f" >/dev/null 2>&1 || true
    done
    unset _f
}

# --------------------------------------------------------------------------
# Opt-in gesture configuration
# --------------------------------------------------------------------------
srom_gesture_config() {
    _conf=${1:-$SROM_STATE_DIR/gestures.conf}
    _mod=${2:-srom300_gestures}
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

# --------------------------------------------------------------------------
# Module state helpers
# --------------------------------------------------------------------------
srom_module_installed() {
    _mi_dir="${SMOOTHROM_MODULES_DIR:-/data/adb/modules}/$1"
    [ -d "$_mi_dir" ] && [ ! -f "$_mi_dir/remove" ]
    _mi_rc=$?
    unset _mi_dir
    return $_mi_rc
}

srom_pack_disabled() {
    _pd=$SROM_STATE_DIR/disabled.conf
    [ -f "$_pd" ] || { unset _pd; return 1; }
    grep -qx "$1" "$_pd" 2>/dev/null
    _pd_rc=$?
    unset _pd
    return $_pd_rc
}

# --------------------------------------------------------------------------
# Overlay packs (v3.0.0 Pro)
# --------------------------------------------------------------------------

srom_pack_prepare() {
    [ -n "${SROM_P:-}" ] || srom_style_load
    srom_cleanup_legacy
}

# --- framework Material 3 palette (light + dark pairs) --------------------
srom_pack_palette() {
    srom_pack_prepare
    if srom_pack_disabled palette; then
        srom_disable_prefix $(srom_prefix)_fw
        srom_setting_restore_all srom300_theme
        srom_restore_dynamic_palette
        srom_log "pack palette disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_fix_dynamic_palette
    srom_log "-- pack: framework palette ($SROM_STYLE, light+dark)"

    # Light scheme
    srom_fw srom300_fw_primary_l        color/system_primary_light                   "$SROM_P"
    srom_fw srom300_fw_on_primary_l     color/system_on_primary_light               0xFFFFFFFF
    srom_fw srom300_fw_pcont_l          color/system_primary_container_light        "$SROM_CHL"
    srom_fw srom300_fw_on_pcont_l       color/system_on_primary_container_light     "$SROM_ONL"
    srom_fw srom300_fw_secondary_l      color/system_secondary_light                "$SROM_S"
    srom_fw srom300_fw_scont_l          color/system_secondary_container_light      "$SROM_CLL"
    srom_fw srom300_fw_on_scont_l       color/system_on_secondary_container_light   "$SROM_ONL"
    srom_fw srom300_fw_tertiary_l       color/system_tertiary_light                 "$SROM_T"
    srom_fw srom300_fw_tcont_l          color/system_tertiary_container_light       "$SROM_CLL"
    srom_fw srom300_fw_on_tcont_l       color/system_on_tertiary_container_light    "$SROM_ONL"
    srom_fw srom300_fw_bg_l             color/system_background_light               "$SROM_BGL"
    srom_fw srom300_fw_surface_l        color/system_surface_light                  "$SROM_SURL"
    srom_fw srom300_fw_sbright_l        color/system_surface_bright_light           0xFFFFFFFF
    srom_fw srom300_fw_sdim_l           color/system_surface_dim_light              "$SROM_CLL"
    srom_fw srom300_fw_sclowest_l       color/system_surface_container_lowest_light 0xFFFFFFFF
    srom_fw srom300_fw_sclow_l          color/system_surface_container_low_light    "$SROM_CLL"
    srom_fw srom300_fw_sc_l             color/system_surface_container_light        "$SROM_CLL"
    srom_fw srom300_fw_schigh_l         color/system_surface_container_high_light   "$SROM_CHL"
    srom_fw srom300_fw_schighest_l      color/system_surface_container_highest_light "$SROM_CHL"
    srom_fw srom300_fw_svariant_l       color/system_surface_variant_light          "$SROM_CLL"
    srom_fw srom300_fw_on_surface_l     color/system_on_surface_light               "$SROM_ONL"
    srom_fw srom300_fw_on_bg_l          color/system_on_background_light            "$SROM_ONL"
    srom_fw srom300_fw_on_svar_l        color/system_on_surface_variant_light       "$SROM_OVL"
    srom_fw srom300_fw_outline_l        color/system_outline_light                  "$SROM_OUTL"
    srom_fw srom300_fw_outline_var_l    color/system_outline_variant_light          "$SROM_OUTL"

    # Dark scheme
    srom_fw srom300_fw_primary_d        color/system_primary_dark                   "$SROM_PD"
    srom_fw srom300_fw_on_primary_d     color/system_on_primary_dark                "$SROM_OPD"
    srom_fw srom300_fw_pcont_d          color/system_primary_container_dark         "$SROM_CHD"
    srom_fw srom300_fw_on_pcont_d       color/system_on_primary_container_dark      "$SROM_OND"
    srom_fw srom300_fw_secondary_d      color/system_secondary_dark                 "$SROM_SD"
    srom_fw srom300_fw_scont_d          color/system_secondary_container_dark       "$SROM_CLD"
    srom_fw srom300_fw_on_scont_d       color/system_on_secondary_container_dark    "$SROM_OND"
    srom_fw srom300_fw_tertiary_d       color/system_tertiary_dark                  "$SROM_TD"
    srom_fw srom300_fw_tcont_d          color/system_tertiary_container_dark        "$SROM_CLD"
    srom_fw srom300_fw_on_tcont_d       color/system_on_tertiary_container_dark     "$SROM_OND"
    srom_fw srom300_fw_bg_d             color/system_background_dark                "$SROM_BGD"
    srom_fw srom300_fw_surface_d        color/system_surface_dark                   "$SROM_SURD"
    srom_fw srom300_fw_sbright_d        color/system_surface_bright_dark            "$SROM_CHD"
    srom_fw srom300_fw_sdim_d           color/system_surface_dim_dark               "$SROM_BGD"
    srom_fw srom300_fw_sclowest_d       color/system_surface_container_lowest_dark  "$SROM_BGD"
    srom_fw srom300_fw_sclow_d          color/system_surface_container_low_dark     "$SROM_CLD"
    srom_fw srom300_fw_sc_d             color/system_surface_container_dark         "$SROM_CLD"
    srom_fw srom300_fw_schigh_d         color/system_surface_container_high_dark    "$SROM_CHD"
    srom_fw srom300_fw_schighest_d      color/system_surface_container_highest_dark "$SROM_CHD"
    srom_fw srom300_fw_svariant_d       color/system_surface_variant_dark           "$SROM_CHD"
    srom_fw srom300_fw_on_surface_d     color/system_on_surface_dark                "$SROM_OND"
    srom_fw srom300_fw_on_bg_d          color/system_on_background_dark             "$SROM_OND"
    srom_fw srom300_fw_on_svar_d        color/system_on_surface_variant_dark        "$SROM_OVD"
    srom_fw srom300_fw_outline_d        color/system_outline_dark                   "$SROM_OVD"
    srom_fw srom300_fw_outline_var_d    color/system_outline_variant_dark           "$SROM_OUTD"
}

# --- SystemUI shade/surface accents --------------------------------------
srom_pack_systemui() {
    srom_pack_prepare
    if srom_pack_disabled systemui; then
        srom_disable_prefix $(srom_prefix)_sysui
        srom_log "pack systemui disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: SystemUI surfaces (Liquid Glass Pro)"
    srom_sysui srom300_sysui_shade      color/shade_scrim_background_dark         0xE60E1520
    srom_sysui srom300_sysui_glass      color/disconnected_network_primary_color  "$SROM_GLSL"
    srom_sysui srom300_sysui_glass2     color/connected_network_primary_color     "$SROM_GLS2L"
}

# --- Dynamic Island-inspired notification tints ----------------------------
srom_pack_dynamic_island() {
    srom_pack_prepare
    if srom_pack_disabled dynamic_island; then
        srom_disable_prefix $(srom_prefix)_island
        srom_log "pack dynamic_island disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: Dynamic Island-inspired notification tints"
    # Island pill background (dark mode)
    srom_sysui srom300_island_bg      color/notification_state_color_dark       "$SROM_ISLAND_BG_D"
    srom_sysui srom300_island_ripple  color/notification_ripple_tinted_color    0x330A84FF
    srom_sysui srom300_island_accent  color/notification_focus_overlay_color    0x1F0A84FF
    # Live-activity surface tint
}

# --- Floating glass panels -------------------------------------------------
srom_pack_floating_panels() {
    srom_pack_prepare
    if srom_pack_disabled floating_panels; then
        srom_disable_prefix $(srom_prefix)_float
        srom_log "pack floating_panels disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: floating panel tints"
    srom_sysui srom300_float_bg       color/qs_dialog_btn_filled_background     "$SROM_GLSL"
    srom_sysui srom300_float_bg2      color/qs_dialog_btn_filled_large_background "$SROM_GLS2L"
    srom_sysui srom300_float_border   color/qs_dialog_btn_outline               "$SROM_GDL"
    srom_sysui srom300_float_ripple   color/qs_tile_ripple_color                0x330A84FF
}

# --- Immersive lock screen -------------------------------------------------
srom_pack_lockscreen() {
    srom_pack_prepare
    if srom_pack_disabled lockscreen; then
        srom_disable_prefix $(srom_prefix)_lock
        srom_log "pack lockscreen disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: lock screen (Immersive Liquid Glass Pro)"
    srom_sysui srom300_lock_shadow       color/keyguard_shadow_color                            0x66000000
    srom_sysui srom300_lock_uswitch      color/keyguard_user_switcher_background_gradient_color 0xB30E1520
    srom_sysui srom300_lock_bouncer      color/bouncer_password_focus_color                     "$SROM_P"
    srom_sysui srom300_lock_avatar       color/kg_user_switcher_avatar_icon_color               0xFFF2F7FF
    srom_sysui srom300_lock_bg           color/kg_user_switcher_rounded_background_color        "$SROM_GLSL"
    srom_sysui srom300_lock_clock        color/clock_default_large                         0xFFFFFFFF
    srom_sysui srom300_lock_media_bg     color/media_player_solid_button_bg                 "$SROM_GLSL"
}

# --- Glass Control Center --------------------------------------------------
srom_pack_controlcenter() {
    srom_pack_prepare
    if srom_pack_disabled controlcenter; then
        srom_disable_prefix $(srom_prefix)_cc
        srom_log "pack controlcenter disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: Control Center (Glass Pro)"
    srom_sysui srom300_cc_btn_text    color/qs_dialog_btn_filled_text_color         "$SROM_ONL"
    srom_sysui srom300_cc_btn_outline color/qs_dialog_btn_outline_text              "$SROM_OVL"
    srom_sysui srom300_cc_header      color/combined_qs_header                      "$SROM_GLSL"
    srom_sysui srom300_cc_footer      color/qs_footer_impl                          "$SROM_GLS2L"
}

# --- Status bar ------------------------------------------------------------
srom_pack_statusbar() {
    srom_pack_prepare
    if srom_pack_disabled statusbar; then
        srom_disable_prefix $(srom_prefix)_sb
        srom_log "pack statusbar disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: status bar (Liquid Glass Pro)"
    srom_sysui srom300_sb_speed       color/status_bar_network_speed_color          "$SROM_P"
    srom_sysui srom300_sb_clock       color/clock_default_small                     0xFFFFFFFF
    srom_sysui srom300_sb_battery     color/bv_status_bar_battery                   0xFFFFFFFF
}

# --- Live-activity surface tints -------------------------------------------
srom_pack_live_activities() {
    srom_pack_prepare
    if srom_pack_disabled live_activities; then
        srom_disable_prefix $(srom_prefix)_live
        srom_log "pack live_activities disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: live-activity surface tints"
    srom_sysui srom300_live_card_bg   color/notification_state_color_dark       "$SROM_ISLAND_BG_D"
    srom_sysui srom300_live_accent    color/bouncer_password_focus_color        "$SROM_P"
}

# --- Charging indicator tints ----------------------------------------------
srom_pack_charging() {
    srom_pack_prepare
    if srom_pack_disabled charging; then
        srom_disable_prefix $(srom_prefix)_charge
        srom_log "pack charging disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: charging indicator tints"
    srom_sysui srom300_charge_bg      color/battery_status_chip               "$SROM_GLSL"
    srom_sysui srom300_charge_bolt    color/batterymeter_bolt_color           "$SROM_CHARGING_GLOW"
    srom_sysui srom300_charge_plus    color/batterymeter_plus_color           "$SROM_CHARGING_GLOW"
}

# --- Edge tint -------------------------------------------------------------
srom_pack_edge_lighting() {
    srom_pack_prepare
    if srom_pack_disabled edge_lighting; then
        srom_disable_prefix $(srom_prefix)_edge
        srom_log "pack edge_lighting disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: edge tint"
    srom_sysui srom300_edge_bg        color/shade_disabled                    "$SROM_SCL"
}

# --- Volume panel tints ----------------------------------------------------
srom_pack_volume() {
    srom_pack_prepare
    if srom_pack_disabled volume; then
        srom_disable_prefix $(srom_prefix)_vol
        srom_log "pack volume disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: volume panel tints"
    srom_sysui srom300_vol_bg         color/volume_dialog_background_color             "$SROM_GLSL"
    srom_sysui srom300_vol_bgblur     color/volume_dialog_background_color_above_blur  "$SROM_GLS2L"
    srom_sysui srom300_vol_slider     color/brightness_slider_overlay_color            "$SROM_SLIDER_L"
    srom_sysui srom300_vol_track      color/brightness_slider_track                    "$SROM_GLS2L"
    srom_sysui srom300_vol_media_bg   color/media_player_solid_button_bg               "$SROM_GLSL"
    srom_sysui srom300_vol_icon       color/media_player_outline_button_bg             "$SROM_OVL"
}

# --- Power menu ------------------------------------------------------------
srom_pack_power() {
    srom_pack_prepare
    if srom_pack_disabled power; then
        srom_disable_prefix $(srom_prefix)_pwr
        srom_log "pack power disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: Power menu (Liquid Glass Pro)"
    srom_sysui srom300_pwr_grid       color/global_actions_grid_background    "$SROM_GLSL"
    srom_sysui srom300_pwr_lite       color/global_actions_lite_background    "$SROM_GLS2L"
    srom_sysui srom300_pwr_text       color/global_actions_shutdown_ui_text   0xFFF2F7FF
    srom_sysui srom300_pwr_item       color/global_actions_power_item         "$SROM_GLSL"
}

# --- Battery ---------------------------------------------------------------
srom_pack_battery() {
    srom_pack_prepare
    if srom_pack_disabled battery; then
        srom_disable_prefix $(srom_prefix)_bat
        srom_log "pack battery disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: Battery (Liquid Glass Pro)"
    srom_sysui srom300_bat_saver      color/batterymeter_saver_color          "$SROM_OK"
}

# --- Brightness ------------------------------------------------------------
srom_pack_brightness() {
    srom_pack_prepare
    if srom_pack_disabled brightness; then
        srom_disable_prefix $(srom_prefix)_bri
        srom_log "pack brightness disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: Brightness slider (Liquid Glass Pro)"
    srom_sysui srom300_bri_overlay    color/brightness_slider_overlay_color      "$SROM_SLIDER_L"
    srom_sysui srom300_bri_track      color/brightness_slider_track              "$SROM_GLS2L"
}

# --- Navigation bar --------------------------------------------------------
srom_pack_navbar() {
    srom_pack_prepare
    if srom_pack_disabled navbar; then
        srom_disable_prefix $(srom_prefix)_nav
        srom_log "pack navbar disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: Navigation bar (Customizable Liquid Glass Pro)"
    srom_sysui srom300_nav_handle_dark   color/navigation_bar_home_handle_dark_color   "$SROM_GLSL"
    srom_sysui srom300_nav_handle_light  color/navigation_bar_home_handle_light_color  "$SROM_GLSL"
}

# --- System dialogs / credential UI ----------------------------------------
srom_pack_dialogs() {
    srom_pack_prepare
    if srom_pack_disabled dialogs; then
        srom_disable_prefix $(srom_prefix)_dlg
        srom_log "pack dialogs disabled by /data/adb/smoothrom/disabled.conf"
        return 0
    fi
    srom_log "-- pack: System dialogs (Liquid Glass Pro)"
    srom_sysui srom300_dlg_accent_l   color/sud_color_accent_light                        "$SROM_P"
    srom_sysui srom300_dlg_accent_d   color/sud_color_accent_dark                         "$SROM_PD"
    srom_sysui srom300_dlg_bg_l       color/sud_glif_background_color_light               "$SROM_GLSL"
    srom_sysui srom300_dlg_bg_d       color/sud_glif_background_color_dark                "$SROM_GLSD"
    srom_sysui srom300_dlg_v3bg_l     color/sud_glif_v3_dialog_background_color_light     "$SROM_GLSL"
    srom_sysui srom300_dlg_v3bg_d     color/sud_glif_v3_dialog_background_color_dark      "$SROM_GLSD"
    srom_sysui srom300_dlg_win_l      color/sud_glif_window_bg_light_color                "$SROM_GLSL"
    srom_sysui srom300_dlg_win_d      color/sud_glif_window_bg_dark_color                 "$SROM_GLSD"
}

# --- Dimension overlays: corner radii for rounded panels -------------------
# ALL-IN-ONE convenience entry point.
srom_pack_all() {
    srom_overlay_cache_init
    srom_pack_palette
    srom_pack_systemui
    srom_pack_dynamic_island
    srom_pack_floating_panels
    srom_pack_lockscreen
    srom_pack_statusbar
    srom_pack_controlcenter
    srom_pack_battery
    srom_pack_volume
    srom_pack_power
    srom_pack_brightness
    srom_pack_navbar
    srom_pack_dialogs
    srom_pack_live_activities
    srom_pack_charging
    srom_pack_edge_lighting
}