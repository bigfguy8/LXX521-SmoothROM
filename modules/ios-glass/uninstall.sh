#!/system/bin/sh
# shellcheck shell=sh disable=SC3043,SC2162
# ios-glass-overlay cleanup — runs on module removal/disable
# Removes fabricated overlays and their .frro/idmap artifacts

LOG=/cache/ios_glass_overlay.log
MODDIR=${0%/*}
[ -f "$MODDIR/tuning_common.sh" ] && . "$MODDIR/tuning_common.sh"
log() {
    if command -v smoothrom_log_rotate >/dev/null 2>&1; then
        smoothrom_log_rotate "$LOG" "$(date): ios-glass uninstall: $*"
    fi
}

log "=== cleanup started ==="

# Disable all ios_glass overlays
for name in ios_glass_surface ios_glass_surface2 ios_glass_accent ios_glass_accent2 \
            ios_glass_accent3 ios_glass_bg \
            ios_glass_clock ios_glass_shade ios_glass_navbar ios_glass_notification; do
    cmd overlay disable "com.android.shell:$name" 2>/dev/null || true
    log "disabled: $name"
done

# Remove fabricated overlay cache files
find /data/resource-cache -iname "*ios_glass*" -type f 2>/dev/null | while read -r f; do
    rm -f "$f"
    log "removed: $f"
done

# Remove lockfile
rm -f /data/local/tmp/ios_glass_overlay.pid 2>/dev/null || true

log "=== cleanup complete ==="
exit 0