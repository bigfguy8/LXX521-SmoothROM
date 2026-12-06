#!/system/bin/sh
# KernelSU uninstall hook for SmoothROM v3.0.0 — ALL-IN-ONE
# Disables only the packs that do not have a standalone module still installed,
# so removing the ALL-IN-ONE never breaks individually installed modules.
# Copied wallpapers/sounds in shared storage are intentionally kept.
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v300_allinone.log}"
srom_log "uninstall requested"

# Check for standalone v3 modules (smoothrom-lxx521-v3-*)
if srom_module_installed smoothrom-lxx521-v3-systemui; then
    srom_log "keeping SystemUI overlays (standalone module installed)"
else
    for _p in srom300_fw srom300_sysui srom300_notif srom300_vol srom300_pwr srom300_bri srom300_nav srom300_dlg; do
        srom_disable_prefix "$_p"
    done
    unset _p
    srom_setting_restore_all smoothrom_theme
fi
if srom_module_installed smoothrom-lxx521-v3-lockscreen; then
    srom_log "keeping lock-screen overlays (standalone module installed)"
else
    srom_disable_prefix "srom300_lock"
fi
if srom_module_installed smoothrom-lxx521-v3-statusbar; then
    srom_log "keeping status-bar overlays (standalone module installed)"
else
    srom_disable_prefix "srom300_sb"
fi
if srom_module_installed smoothrom-lxx521-v3-controlcenter; then
    srom_log "keeping Control Center overlays (standalone module installed)"
else
    srom_disable_prefix "srom300_cc"
fi
if srom_module_installed smoothrom-lxx521-v3-battery; then
    srom_log "keeping battery overlays (standalone module installed)"
else
    srom_disable_prefix "srom300_bat"
fi
if srom_module_installed smoothrom-lxx521-v3-gestures; then
    srom_log "keeping gesture settings (standalone module installed)"
else
    srom_setting_restore_all smoothrom_gestures
fi

srom_restart_sysui
srom_log "uninstall complete - shared-storage media kept"