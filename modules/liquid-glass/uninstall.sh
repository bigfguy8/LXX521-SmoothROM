#!/system/bin/sh
# shellcheck shell=sh
# Reverses every overlay owned by systemui-liquid-glass. No /system writes.
LOG=/cache/sysui_liquid_glass.log
MODDIR=${0%/*}
[ -f "$MODDIR/tuning_common.sh" ] && . "$MODDIR/tuning_common.sh"
log() {
    if command -v smoothrom_log_rotate >/dev/null 2>&1; then
        smoothrom_log_rotate "$LOG" "$(date): [SYSUI_GLASS] uninstall: $*"
    fi
}
for n in sysui_glass_speed sysui_glass_qs_btn sysui_glass_text; do
    cmd overlay disable "com.android.shell:$n" 2>/dev/null || true
    rm -f /data/resource-cache/com.android.shell-"$n"-* 2>/dev/null || true
    rm -f /data/resource-cache/data@resource-cache@com.android.shell-"$n"-* 2>/dev/null || true
    log "removed $n"
done
rm -f /data/local/tmp/sysui_liquid_glass.pid 2>/dev/null || true
log "=== uninstall complete ==="
exit 0
