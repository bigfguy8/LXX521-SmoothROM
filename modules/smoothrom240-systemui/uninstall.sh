#!/system/bin/sh
# KernelSU uninstall hook for SmoothROM v2.5.0 — SystemUI Ultimate
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v250_systemui.log}"
srom_log "uninstall requested"
for _p in srom250_fw srom250_sysui srom250_notif srom250_vol srom250_pwr srom250_bri srom250_nav srom250_dlg; do
    srom_disable_prefix "$_p"
done
unset _p
srom_setting_restore_all srom240_theme
srom_restart_sysui
srom_log "uninstall complete"
