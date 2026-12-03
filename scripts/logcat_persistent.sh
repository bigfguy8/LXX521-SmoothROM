#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
LOG_FILE="/cache/logcat_persistent.txt"
MAX_LINES=50000
if [ -f "$LOG_FILE" ]; then
    lines=$(wc -l < "$LOG_FILE" 2>/dev/null || echo 0)
    if [ "$lines" -gt "$MAX_LINES" ]; then
        tail -n $((MAX_LINES / 2)) "$LOG_FILE" > "${LOG_FILE}.tmp" && mv "${LOG_FILE}.tmp" "$LOG_FILE"
    fi
fi
logcat -f /cache/logcat_persistent.txt -v threadtime -n 10 -r 10000 -s "*:V" &