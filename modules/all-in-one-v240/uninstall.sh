#!/system/bin/sh
# KernelSU uninstall hook for SmoothROM v2.4.1 — ALL-IN-ONE
# Disables only the packs that do not have a standalone module still installed,
# so removing the ALL-IN-ONE never breaks individually installed modules.
# Copied wallpapers/sounds in shared storage are intentionally kept.
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v241_allinone.log}"
srom_log "uninstall requested"

if srom_module_installed smoothrom240-systemui; then
    srom_log "keeping SystemUI overlays (standalone module installed)"
else
    srom_disable_prefix "srom240_sysui"
    srom_disable_prefix "srom240_fw"
    srom_setting_restore_all srom240_theme
fi
if srom_module_installed smoothrom240-lockscreen; then
    srom_log "keeping lock-screen overlays (standalone module installed)"
else
    srom_disable_prefix "srom240_lock"
fi
if srom_module_installed smoothrom240-statusbar; then
    srom_log "keeping status-bar overlays (standalone module installed)"
else
    srom_disable_prefix "srom240_sb"
fi
if srom_module_installed smoothrom240-controlcenter; then
    srom_log "keeping Control Center overlays (standalone module installed)"
else
    srom_disable_prefix "srom240_cc"
fi
if srom_module_installed smoothrom240-battery; then
    srom_log "keeping battery overlays (standalone module installed)"
else
    srom_disable_prefix "srom240_bat"
fi
if srom_module_installed smoothrom240-gestures; then
    srom_log "keeping gesture settings (standalone module installed)"
else
    srom_setting_restore_all srom240_gestures
fi

am force-stop com.android.systemui 2>/dev/null || true
srom_log "uninstall complete - shared-storage media kept"
