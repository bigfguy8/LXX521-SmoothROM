#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
LOG_FILE="/cache/logcat_persistent.txt"
MAX_LINES=20000
if [ -f "$LOG_FILE" ]; then
    lines=$(wc -l < "$LOG_FILE" 2>/dev/null || echo 0)
    if [ "$lines" -gt "$MAX_LINES" ]; then
        tail -n $((MAX_LINES / 2)) "$LOG_FILE" > "${LOG_FILE}.tmp" && mv "${LOG_FILE}.tmp" "$LOG_FILE"
    fi
fi
# 3 rotated files x 5 MB = ~15 MB hard cap (was 10 x 10 MB = ~100 MB).
logcat -f "$LOG_FILE" -v threadtime -n 3 -r 5000 -s "*:V" &