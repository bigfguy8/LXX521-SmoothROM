#!/system/bin/sh
# shellcheck shell=sh disable=SC3043,SC2162
# Wake Lock Detector v2.1 - Log wake locks >30s
# Fixed: use POSIX [[:space:]] instead of \s (Android grep doesn't support \s)

[ -f "${0%/*}/tuning_compat.sh" ] && . "${0%/*}/tuning_compat.sh"
LOG_FILE="/cache/wake_locks.log"

(
    while true; do
        dumpsys power 2>/dev/null | grep -A2 "Wake Locks:" | grep -E "^[[:space:]]+[a-zA-Z]" | while read -r line; do
            duration=$(echo "$line" | grep -oE '[0-9]+ms' | head -1 | tr -d 'ms')
            if [ -n "$duration" ] && [ "$duration" -gt 30000 ]; then
                smoothrom_log_rotate "$LOG_FILE" "$(date): Long wake lock detected: $line"
            fi
        done
        sleep 60
    done
) &

echo "Wake lock detector started"