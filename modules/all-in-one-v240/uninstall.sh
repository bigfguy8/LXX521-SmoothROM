#!/system/bin/sh
# KernelSU uninstall hook for SmoothROM v2.4.0 — ALL-IN-ONE
# Removes only runtime overlays prefixed srom240_ plus gesture setting backups.
# Copied wallpapers/sounds in shared storage are intentionally kept.
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v240_allinone.log}"
srom_log "uninstall requested"
srom_disable_prefix srom240_
srom_setting_restore_all srom240_gestures
srom_setting_restore_all srom240_theme
am force-stop com.android.systemui 2>/dev/null || true
srom_log "uninstall complete - shared-storage media kept"
