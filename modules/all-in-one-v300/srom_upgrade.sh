#!/system/bin/sh
# srom_upgrade.sh - Universal root-platform upgrade logic for SmoothROM v3.1.0
# Centralized shared functions for upgrade, persistence, and rollback across all platforms.
# Usage: . "$MODDIR/srom_upgrade.sh"

# Ensure srom_setting_update is available as no-op if srom_lib.sh not loaded
if ! type srom_setting_update >/dev/null 2>&1; then
    srom_setting_update() {
        :
    }
fi

# Ensure srom_disable_prefix is available as no-op if srom_lib.sh not loaded
if ! type srom_disable_prefix >/dev/null 2>&1; then
    srom_disable_prefix() {
        :
    }
fi

# Ensure srom_enable_prefix is available as no-op if srom_lib.sh not loaded
if ! type srom_enable_prefix >/dev/null 2>&1; then
    srom_enable_prefix() {
        :
    }
fi

# ===========================================================================
# srom_upgrade_save_state - Save all user settings before upgrade
# ===========================================================================
srom_upgrade_save_state() {
    NAV_before=""
    if [ -f "$STATE_DIR/settings" ]; then
        NAV_before=$(grep 'navigation_mode=' "$STATE_DIR/settings" | cut -d= -f2)
    fi
    printf 'NAV_BEFORE=%s\n' "$NAV_before" > "$STATE_DIR/upgrade_navigation.bak"

    THEME_before=""
    if [ -f "$STATE_DIR/settings" ]; then
        THEME_before=$(grep 'theme_customization_overlay_packages=' "$STATE_DIR/settings" | cut -d= -f2-)
    fi
    printf 'THEME_BEFORE=%s\n' "$THEME_before" > "$STATE_DIR/upgrade_theme.bak"

    DYN_before=0
    if [ -d "$MODPATH" ]; then
        for _o in "$MODPATH"/overlay/srom300_*; do
            [ -e "$_o" ] && DYN_before=$((DYN_before + 1))
        done
    fi
    printf 'DYN_BEFORE=%d\n' "$DYN_before" > "$STATE_DIR/upgrade_palette.bak"

    srom_log "upgrade state saved: nav=$NAV_before theme=$THEME_before palette=$DYN_before"
}

# ===========================================================================
# srom_upgrade_restore_state - Restore user settings after upgrade
# ===========================================================================
srom_upgrade_restore_state() {
    if [ -f "$STATE_DIR/upgrade_navigation.bak" ]; then
        NAV_saved=$(grep 'NAV_BEFORE=' "$STATE_DIR/upgrade_navigation.bak" | cut -d= -f2)
        if [ -n "$NAV_saved" ] && [ "$NAV_saved" != "0" ]; then
            srom_setting_update navigation_mode="$NAV_saved" 2>/dev/null || true
        fi
        rm -f "$STATE_DIR/upgrade_navigation.bak"
    fi

    if [ -f "$STATE_DIR/upgrade_theme.bak" ]; then
        THEME_saved=$(grep 'THEME_BEFORE=' "$STATE_DIR/upgrade_theme.bak" | cut -d= -f2)
        if [ -n "$THEME_saved" ]; then
            srom_setting_update theme_customization_overlay_packages="$THEME_saved" 2>/dev/null || true
        fi
        rm -f "$STATE_DIR/upgrade_theme.bak"
    fi

    if [ -f "$STATE_DIR/upgrade_palette.bak" ]; then
        DYN_saved=$(grep 'DYN_BEFORE=' "$STATE_DIR/upgrade_palette.bak" | cut -d= -f2)
        if [ -n "$DYN_saved" ] && [ "$DYN_saved" -gt 0 ]; then
            for _o in "$MODPATH"/overlay/srom300_*; do
                [ -e "$_o" ] && srom_enable_prefix "$_o" 2>/dev/null || true
            done
        fi
        rm -f "$STATE_DIR/upgrade_palette.bak"
    fi

    srom_log "upgrade state restored after upgrade"
}

# ===========================================================================
# srom_upgrade_preserve_media - Copy user media to shared storage (additive)
# ===========================================================================
srom_upgrade_preserve_media() {
    if [ -d "$MODDIR/system/media/wallpapers" ]; then
        mkdir -p "$SROM_SDCARD/Pictures/SmoothROM/Wallpapers"
        for _f in "$MODDIR"/system/media/wallpapers/*.jpg; do
            [ -e "$_f" ] && cp -n "$_f" "$SROM_SDCARD/Pictures/SmoothROM/Wallpapers/" 2>/dev/null || true
        done
    fi

    if [ -d "$MODDIR/assets/sounds/ringtones" ]; then
        mkdir -p "$SROM_SDCARD/Ringtones"
        for _f in "$MODDIR"/assets/sounds/ringtones/*.ogg; do
            [ -e "$_f" ] && cp -n "$_f" "$SROM_SDCARD/Ringtones/" 2>/dev/null || true
        done
    fi

    if [ -d "$MODDIR/assets/sounds/notifications" ]; then
        mkdir -p "$SROM_SDCARD/Notifications"
        for _f in "$MODDIR"/assets/sounds/notifications/*.ogg; do
            [ -e "$_f" ] && cp -n "$_f" "$SROM_SDCARD/Notifications/" 2>/dev/null || true
        done
    fi

    if [ -d "$MODDIR/assets/sounds/alarms" ]; then
        mkdir -p "$SROM_SDCARD/Alarms"
        for _f in "$MODDIR"/assets/sounds/alarms/*.ogg; do
            [ -e "$_f" ] && cp -n "$_f" "$SROM_SDCARD/Alarms/" 2>/dev/null || true
        done
    fi

    srom_log "upgrade media preserved additively to shared storage"
}

# ===========================================================================
# srom_upgrade_atomic - Create rollback snapshot for atomic upgrade
# Outputs: snapshot directory path
# ===========================================================================
srom_upgrade_atomic() {
    snap="$MODPATH/.upgrade_snapshot_$(date +%s)"
    mkdir -p "$snap"

    for _o in "$MODPATH"/overlay/srom300_*; do
        [ -e "$_o" ] && cp -R "$_o" "$snap/" 2>/dev/null || true
    done

    if [ -f "$STATE_DIR/settings" ]; then
        cp "$STATE_DIR/settings" "$snap/settings" 2>/dev/null || true
    fi

    if [ -d "$SROM_SDCARD/Pictures/SmoothROM/Wallpapers" ]; then
        mkdir -p "$snap/Wallpapers"
        for _f in "$SROM_SDCARD"/Pictures/SmoothROM/Wallpapers/*.jpg; do
            [ -e "$_f" ] && cp -R "$_f" "$snap/Wallpapers" 2>/dev/null || true
        done
    fi

    printf '%s' "$snap"
}

# ===========================================================================
# srom_upgrade_recover - Recover from interrupted upgrade
# ===========================================================================
srom_upgrade_recover() {
    snap="${1:-}"
    if [ -z "$snap" ]; then
        snap=$(find "$MODPATH"/.upgrade_snapshot_* 2>/dev/null | sort -t_ -k3 -n | tail -1)
    fi

    if [ -z "$snap" ] || [ ! -d "$snap" ]; then
        srom_log "no upgrade snapshot found for recovery"
        return 1
    fi

    srom_log "recovering from interrupted upgrade (snapshot: $snap)"

    for _o in "$MODPATH"/overlay/srom300_*; do
        [ -e "$_o" ] && srom_disable_prefix "$(basename "$_o")" 2>/dev/null || true
    done

    if [ -d "$snap/overlay" ]; then
        rm -rf "$MODPATH"/overlay
        cp -R "$snap"/overlay "$MODPATH"/ 2>/dev/null || true
    fi

    if [ -f "$snap/settings" ]; then
        cp "$snap/settings" "$STATE_DIR/settings" 2>/dev/null || true
    fi

    if [ -d "$snap/Wallpapers" ]; then
        mkdir -p "$SROM_SDCARD/Pictures/SmoothROM"
        for _f in "$snap"/Wallpapers/*.jpg; do
            [ -e "$_f" ] && cp -R "$_f" "$SROM_SDCARD/Pictures/SmoothROM/" 2>/dev/null || true
        done
    fi

    rm -rf "$snap"

    srom_log "upgrade recovery complete"
    return 0
}

# ===========================================================================
# srom_upgrade_verify_settings - Verify settings not corrupted after upgrade
# Returns: 0 if OK, 1 if errors found
# ===========================================================================
srom_upgrade_verify_settings() {
    errors=0

    if [ -f "$STATE_DIR/settings" ]; then
        nav=$(grep 'navigation_mode=' "$STATE_DIR/settings" | cut -d= -f2)
        if [ -n "$nav" ] && [ "$nav" != "0" ] && [ "$nav" != "1" ] && [ "$nav" != "2" ]; then
            srom_log "upgrade: invalid navigation_mode $nav"
            errors=$((errors + 1))
        fi

        theme=$(grep 'theme_customization_overlay_packages=' "$STATE_DIR/settings" | cut -d= -f2-)
        if [ -z "$theme" ]; then
            srom_log "upgrade: theme_customization_overlay_packages became empty"
            errors=$((errors + 1))
        fi
    else
        srom_log "upgrade: $STATE_DIR/settings missing after upgrade"
        errors=$((errors + 1))
    fi

    if [ -d "$MODPATH/overlay" ]; then
        dyn_count=0
        for _o in "$MODPATH"/overlay/srom300_*; do
            [ -e "$_o" ] && dyn_count=$((dyn_count + 1))
        done
        if [ "$dyn_count" -gt 20 ]; then
            srom_log "upgrade: too many dynamic palette overlays ($dyn_count)"
            errors=$((errors + 1))
        fi
    fi

    if [ "$errors" -eq 0 ]; then
        srom_log "upgrade settings verification passed"
    else
        srom_log "upgrade settings verification: $errors error(s)"
    fi

    return $errors
}

# ===========================================================================
# srom_upgrade_platform_check - Verify current platform matches expected
# ===========================================================================
srom_upgrade_platform_check() {
    expected="$1"
    if [ "$SROM_ROOT_PLATFORM" != "$expected" ]; then
        srom_log "upgrade: expected platform $expected but got $SROM_ROOT_PLATFORM"
        return 1
    fi
    return 0
}

srom_log() {
    msg="[srom_upgrade] $1"
    if [ -n "${SROM_LOG_FILE:-}" ]; then
        printf '%s\n' "$msg" >> "$SROM_LOG_FILE" 2>/dev/null || true
    else
        printf '%s\n' "$msg"
    fi
}
