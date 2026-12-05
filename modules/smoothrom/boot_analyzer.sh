#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
[ -f "${0%/*}/tuning_common.sh" ] && . "${0%/*}/tuning_common.sh"
LOG_FILE=/cache/boot_analysis.log
{
    smoothrom_log_rotate "$LOG_FILE" "=== Boot Analysis $(date) ==="
    smoothrom_log_rotate "$LOG_FILE" "Boot completed: $(getprop sys.boot_completed)"
    smoothrom_log_rotate "$LOG_FILE" "Boot reason: $(getprop ro.boot.bootreason 2>/dev/null || echo 'unknown')"
    smoothrom_log_rotate "$LOG_FILE" "Kernel: $(cat /proc/version)"
    uptime=$(awk '{print $1}' /proc/uptime 2>/dev/null || echo 0)
    smoothrom_log_rotate "$LOG_FILE" "Uptime: ${uptime}s"
    smoothrom_log_rotate "$LOG_FILE" "=== End Boot Analysis ==="
} &
