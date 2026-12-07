#!/system/bin/sh
# KernelSU uninstall hook for SmoothROM v3.0.0 — ALL-IN-ONE
# Removes every v3.0.0 overlay pack and restores settings this module changed.
# Copied wallpapers/sounds in shared storage are intentionally kept.
MODDIR=${0%/*}
. "$MODDIR/system/bin/srom_lib.sh" 2>/dev/null || exit 0
SROM_LOG_FILE="${SROM_LOG_FILE:-/cache/smoothrom_v300_allinone.log}"
srom_log "uninstall requested"

for _p in srom300_fw srom300_sysui srom300_island srom300_float \
          srom300_lock srom300_sb srom300_cc srom300_bat srom300_vol \
          srom300_pwr srom300_bri srom300_nav srom300_dlg srom300_dim \
          srom300_live srom300_charge srom300_edge; do
    srom_disable_prefix "$_p"
done
unset _p

srom_setting_restore_all srom300_theme
srom_setting_restore_all srom300_gestures
srom_restore_dynamic_palette

srom_restart_sysui
srom_log "uninstall complete - shared-storage media kept"
