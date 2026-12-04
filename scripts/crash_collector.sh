#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
[ -f "${0%/*}/tuning_compat.sh" ] && . "${0%/*}/tuning_compat.sh"
CRASH_DIR="/cache/crashes"
mkdir -p "$CRASH_DIR"
cp -R /data/tombstones/* "$CRASH_DIR/tombstones_$(date +%s)_" 2>/dev/null || true
cp /data/anr/*.txt "$CRASH_DIR/anr_"$(date +%s)_ 2>/dev/null || true
logcat -d -f "$CRASH_DIR/logcat_$(date +%s).txt" 2>/dev/null || true
dmesg > "$CRASH_DIR/dmesg_$(date +%s).txt" 2>/dev/null || true
tar -czf "$CRASH_DIR/crash_$(date +%s).tar.gz" -C "$CRASH_DIR" . 2>/dev/null || true
ls -t "$CRASH_DIR"/crash_*.tar.gz 2>/dev/null | tail -n +6 | xargs rm -f 2>/dev/null || true
# Keep raw artifacts bounded too so /cache cannot fill on long uptimes.
find "$CRASH_DIR" -type f -mtime +7 -delete 2>/dev/null || true
smoothrom_log_rotate /cache/crash_collector.log "$(date): crash artifacts collected, retention 7 days / 5 archives"