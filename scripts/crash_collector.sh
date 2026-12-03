#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
CRASH_DIR="/cache/crashes"
mkdir -p "$CRASH_DIR"
cp -r /data/tombstones/* "$CRASH_DIR/tombstones_"$(date +%s)_ 2>/dev/null || true
cp /data/anr/*.txt "$CRASH_DIR/anr_"$(date +%s)_ 2>/dev/null || true
logcat -d -f "$CRASH_DIR/logcat_$(date +%s).txt" 2>/dev/null || true
dmesg > "$CRASH_DIR/dmesg_$(date +%s).txt" 2>/dev/null || true
tar -czf "$CRASH_DIR/crash_$(date +%s).tar.gz" -C "$CRASH_DIR" . 2>/dev/null || true
ls -t "$CRASH_DIR"/crash_*.tar.gz 2>/dev/null | tail -n +6 | xargs rm -f 2>/dev/null || true