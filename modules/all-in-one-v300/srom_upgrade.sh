#!/system/bin/sh
# srom_upgrade.sh - shared root-platform upgrade/persistence helpers.
# Common to KernelSU Next, KernelSU, Magisk, and systemless installs.
# Usage: . "$MODDIR/srom_upgrade.sh"

if ! type srom_log >/dev/null 2>&1; then
    srom_log() {
        _sul_msg="[srom_upgrade] $1"
        if [ -n "${SROM_LOG_FILE:-}" ]; then
            printf '%s\n' "$_sul_msg" >> "$SROM_LOG_FILE" 2>/dev/null || true
        else
            printf '%s\n' "$_sul_msg"
        fi
        unset _sul_msg
    }
fi

# srom_setting_update <key>=<value>
# Uses the shared library helper when present; otherwise talks to the
# platform-neutral Android settings command directly.
if ! type srom_setting_write >/dev/null 2>&1 && ! type srom_setting_update >/dev/null 2>&1; then
    srom_setting_write() {
        _su_key=$1; _su_val=$2
        case "$_su_val" in
            ''|null) settings delete secure "$_su_key" 2>/dev/null ;;
            *)       settings put secure "$_su_key" "$_su_val" 2>/dev/null ;;
        esac
        _su_rc=$?
        unset _su_key _su_val
        return $_su_rc
    }
fi

if ! type srom_setting_update >/dev/null 2>&1; then
    srom_setting_update() {
        _su_pair=$1
        case "$_su_pair" in
            *=*) ;;
            *) return 1 ;;
        esac
        _su_key=${_su_pair%%=*}
        _su_val=${_su_pair#*=}
        case "$_su_key" in
            ''|*[!A-Za-z0-9_]*) unset _su_pair _su_key _su_val; return 1 ;;
        esac
        srom_setting_write "$_su_key" "$_su_val"
        _su_rc=$?
        unset _su_pair _su_key _su_val
        return $_su_rc
    }
fi

if ! type srom_disable_prefix >/dev/null 2>&1; then
    srom_disable_prefix() {
        :
    }
fi

if ! type srom_enable_prefix >/dev/null 2>&1; then
    srom_enable_prefix() {
        _se_name=${1##*/}
        [ -n "$_se_name" ] || { unset _se_name; return 1; }
        cmd overlay enable "com.android.shell:$_se_name" 2>/dev/null
        _se_rc=$?
        unset _se_name
        return $_se_rc
    }
fi

_srom_upgrade_secure_get() {
    settings get secure "$1" 2>/dev/null || true
}

_srom_upgrade_clean_value() {
    case "$1" in ''|null) printf '' ;; *) printf '%s' "$1" ;; esac
}

# ===========================================================================
# srom_upgrade_save_state - Save user settings before an upgrade
# ===========================================================================
srom_upgrade_save_state() {
    mkdir -p "$STATE_DIR" 2>/dev/null || return 1

    NAV_before=""
    if [ -f "$STATE_DIR/settings" ]; then
        NAV_before=$(grep '^navigation_mode=' "$STATE_DIR/settings" 2>/dev/null | head -n 1 | cut -d= -f2)
    fi
    [ -n "$NAV_before" ] || NAV_before=$(_srom_upgrade_clean_value "$(_srom_upgrade_secure_get navigation_mode)")
    printf 'NAV_BEFORE=%s\n' "$NAV_before" > "$STATE_DIR/upgrade_navigation.bak" || return 1

    THEME_before=""
    if [ -f "$STATE_DIR/settings" ]; then
        THEME_before=$(grep '^theme_customization_overlay_packages=' "$STATE_DIR/settings" 2>/dev/null \
            | head -n 1 | cut -d= -f2-)
    fi
    if [ -z "$THEME_before" ]; then
        THEME_before=$(_srom_upgrade_clean_value "$(_srom_upgrade_secure_get theme_customization_overlay_packages)")
    fi
    printf 'THEME_BEFORE=%s\n' "$THEME_before" > "$STATE_DIR/upgrade_theme.bak" || return 1

    DYN_before=0
    if [ -d "$MODPATH/overlay" ]; then
        for _o in "$MODPATH"/overlay/srom300_*; do
            [ -e "$_o" ] && DYN_before=$((DYN_before + 1))
        done
    fi
    printf 'DYN_BEFORE=%d\n' "$DYN_before" > "$STATE_DIR/upgrade_palette.bak" || return 1

    srom_log "upgrade state saved: nav=$NAV_before theme=$THEME_before palette=$DYN_before"
    unset _o
    return 0
}

# ===========================================================================
# srom_upgrade_restore_state - Restore user settings after an upgrade
# ===========================================================================
srom_upgrade_restore_state() {
    if [ -f "$STATE_DIR/upgrade_navigation.bak" ]; then
        NAV_saved=$(grep '^NAV_BEFORE=' "$STATE_DIR/upgrade_navigation.bak" 2>/dev/null \
            | head -n 1 | cut -d= -f2-)
        if [ -n "$NAV_saved" ]; then
            srom_setting_update "navigation_mode=$NAV_saved" 2>/dev/null || true
        fi
        rm -f "$STATE_DIR/upgrade_navigation.bak"
    fi

    if [ -f "$STATE_DIR/upgrade_theme.bak" ]; then
        THEME_saved=$(grep '^THEME_BEFORE=' "$STATE_DIR/upgrade_theme.bak" 2>/dev/null \
            | head -n 1 | cut -d= -f2-)
        if [ -n "$THEME_saved" ]; then
            srom_setting_update "theme_customization_overlay_packages=$THEME_saved" 2>/dev/null || true
        fi
        rm -f "$STATE_DIR/upgrade_theme.bak"
    fi

    if [ -f "$STATE_DIR/upgrade_palette.bak" ]; then
        DYN_saved=$(grep '^DYN_BEFORE=' "$STATE_DIR/upgrade_palette.bak" 2>/dev/null \
            | head -n 1 | cut -d= -f2-)
        case "$DYN_saved" in ''|*[!0-9]*) DYN_saved=0 ;; esac
        if [ "$DYN_saved" -gt 0 ]; then
            for _o in "$MODPATH"/overlay/srom300_*; do
                [ -e "$_o" ] && srom_enable_prefix "$_o" 2>/dev/null || true
            done
        fi
        rm -f "$STATE_DIR/upgrade_palette.bak"
    fi

    srom_log "upgrade state restored after upgrade"
    unset _o
    return 0
}

# ===========================================================================
# srom_upgrade_preserve_media - Copy module media additively to shared storage
# ===========================================================================
srom_upgrade_preserve_media() {
    _up_sd=${SROM_SDCARD:-/sdcard}

    _up_copy_dir() {
        _uc_src=$1; _uc_dst=$2
        [ -d "$_uc_src" ] || { unset _uc_src _uc_dst; return 0; }
        mkdir -p "$_uc_dst" 2>/dev/null || {
            srom_log "upgrade: cannot create $_uc_dst"
            unset _uc_src _uc_dst
            return 1
        }
        _uc_n=0
        for _uc_f in "$_uc_src"/*; do
            [ -e "$_uc_f" ] || continue
            _uc_b=${_uc_f##*/}
            if [ ! -e "$_uc_dst/$_uc_b" ]; then
                cp "$_uc_f" "$_uc_dst/$_uc_b" 2>/dev/null || continue
                _uc_n=$((_uc_n + 1))
            fi
        done
        [ "$_uc_n" -gt 0 ] && srom_log "upgrade: preserved $_uc_n new file(s) in $_uc_dst"
        unset _uc_src _uc_dst _uc_n _uc_f _uc_b
        return 0
    }

    _up_copy_dir "$MODDIR/system/media/wallpapers" "$_up_sd/Pictures/SmoothROM/Wallpapers" || true
    _up_copy_dir "$MODDIR/assets/sounds/ringtones" "$_up_sd/Ringtones" || true
    _up_copy_dir "$MODDIR/assets/sounds/notifications" "$_up_sd/Notifications" || true
    _up_copy_dir "$MODDIR/assets/sounds/alarms" "$_up_sd/Alarms" || true

    srom_log "upgrade media preserved additively to shared storage"
    unset _up_sd
    return 0
}

# ===========================================================================
# srom_upgrade_atomic - Create a rollback snapshot before an upgrade
# Prints the snapshot directory path.
# ===========================================================================
srom_upgrade_atomic() {
    _ua_snap="$MODPATH/.upgrade_snapshot_$(date +%s)"
    mkdir -p "$_ua_snap/overlay" 2>/dev/null || return 1

    _ua_files=0
    for _o in "$MODPATH"/overlay/srom300_*; do
        [ -e "$_o" ] || continue
        cp -R "$_o" "$_ua_snap/overlay/" 2>/dev/null || true
        _ua_files=$((_ua_files + 1))
    done
    [ "$_ua_files" -gt 0 ] || rmdir "$_ua_snap/overlay" 2>/dev/null || true

    if [ -f "$STATE_DIR/settings" ]; then
        cp "$STATE_DIR/settings" "$_ua_snap/settings" 2>/dev/null || true
    fi
    if [ -d "$STATE_DIR/backup" ]; then
        mkdir -p "$_ua_snap/backup" 2>/dev/null && \
            cp -R "$STATE_DIR/backup/." "$_ua_snap/backup/" 2>/dev/null || true
    fi

    _ua_sd=${SROM_SDCARD:-/sdcard}
    if [ -d "$_ua_sd/Pictures/SmoothROM/Wallpapers" ]; then
        mkdir -p "$_ua_snap/Wallpapers" 2>/dev/null || true
        for _f in "$_ua_sd"/Pictures/SmoothROM/Wallpapers/*.jpg; do
            [ -e "$_f" ] && cp "$_f" "$_ua_snap/Wallpapers/" 2>/dev/null || true
        done
    fi

    printf '%s' "$_ua_snap"
    unset _ua_snap _ua_files _ua_sd _o _f
}

# ===========================================================================
# srom_upgrade_recover - Recover from an interrupted upgrade
# ===========================================================================
srom_upgrade_recover() {
    _ur_snap=${1:-}
    if [ -z "$_ur_snap" ]; then
        _ur_snap=$(find "$MODPATH" -maxdepth 1 -type d -name '.upgrade_snapshot_*' 2>/dev/null \
            | sort | tail -n 1)
    fi

    if [ -z "$_ur_snap" ] || [ ! -d "$_ur_snap" ]; then
        srom_log "no upgrade snapshot found for recovery"
        unset _ur_snap
        return 1
    fi

    srom_log "recovering from interrupted upgrade (snapshot: $_ur_snap)"

    for _o in "$MODPATH"/overlay/srom300_*; do
        [ -e "$_o" ] || continue
        srom_disable_prefix "${_o##*/}" 2>/dev/null || true
    done

    if [ -d "$_ur_snap/overlay" ]; then
        rm -rf "$MODPATH/overlay"
        mkdir -p "$MODPATH"
        cp -R "$_ur_snap/overlay" "$MODPATH/overlay" 2>/dev/null || true
    fi

    if [ -f "$_ur_snap/settings" ]; then
        mkdir -p "$STATE_DIR" 2>/dev/null || true
        cp "$_ur_snap/settings" "$STATE_DIR/settings" 2>/dev/null || true
    fi
    if [ -d "$_ur_snap/backup" ]; then
        mkdir -p "$STATE_DIR" 2>/dev/null || true
        rm -rf "$STATE_DIR/backup"
        cp -R "$_ur_snap/backup" "$STATE_DIR/backup" 2>/dev/null || true
    fi

    if [ -d "$_ur_snap/Wallpapers" ]; then
        _ur_sd=${SROM_SDCARD:-/sdcard}
        mkdir -p "$_ur_sd/Pictures/SmoothROM/Wallpapers" 2>/dev/null || true
        for _f in "$_ur_snap"/Wallpapers/*.jpg; do
            [ -e "$_f" ] && cp "$_f" "$_ur_sd/Pictures/SmoothROM/Wallpapers/" 2>/dev/null || true
        done
    fi

    rm -rf "$_ur_snap"
    srom_log "upgrade recovery complete"
    unset _ur_snap _o _f _ur_sd
    return 0
}

# ===========================================================================
# srom_upgrade_verify_settings - Verify settings were not corrupted
# Returns: 0 if OK, non-zero number of errors otherwise.
# ===========================================================================
srom_upgrade_verify_settings() {
    _uv_errors=0

    if [ -f "$STATE_DIR/settings" ]; then
        _uv_nav=$(grep '^navigation_mode=' "$STATE_DIR/settings" 2>/dev/null \
            | head -n 1 | cut -d= -f2)
        case "$_uv_nav" in
            ''|0|1|2) ;;
            *) srom_log "upgrade: invalid navigation_mode $_uv_nav"; _uv_errors=$((_uv_errors + 1)) ;;
        esac

        _uv_theme=$(grep '^theme_customization_overlay_packages=' "$STATE_DIR/settings" 2>/dev/null \
            | head -n 1 | cut -d= -f2-)
        if [ -z "$_uv_theme" ]; then
            srom_log "upgrade: theme_customization_overlay_packages became empty"
            _uv_errors=$((_uv_errors + 1))
        fi
    elif command -v settings >/dev/null 2>&1; then
        _uv_nav=$(_srom_upgrade_clean_value "$(_srom_upgrade_secure_get navigation_mode)")
        case "$_uv_nav" in
            ''|0|1|2) ;;
            *) srom_log "upgrade: invalid live navigation_mode $_uv_nav"; _uv_errors=$((_uv_errors + 1)) ;;
        esac
    fi

    if [ -d "$MODPATH/overlay" ]; then
        _uv_dyn=0
        for _o in "$MODPATH"/overlay/srom300_*; do
            [ -e "$_o" ] && _uv_dyn=$((_uv_dyn + 1))
        done
        if [ "$_uv_dyn" -gt 20 ]; then
            srom_log "upgrade: too many dynamic palette overlays ($_uv_dyn)"
            _uv_errors=$((_uv_errors + 1))
        fi
    fi

    if [ "$_uv_errors" -eq 0 ]; then
        srom_log "upgrade settings verification passed"
    else
        srom_log "upgrade settings verification: $_uv_errors error(s)"
    fi

    unset _uv_nav _uv_theme _uv_dyn _o
    return "$_uv_errors"
}

# ===========================================================================
# srom_upgrade_platform_check - Verify current platform matches expected
# ===========================================================================
srom_upgrade_platform_check() {
    _up_expected=${1:-}
    _up_actual=${SROM_ROOT_PLATFORM:-none}
    if [ "$_up_actual" != "$_up_expected" ]; then
        srom_log "upgrade: expected platform $_up_expected but got $_up_actual"
        unset _up_expected _up_actual
        return 1
    fi
    unset _up_expected _up_actual
    return 0
}
