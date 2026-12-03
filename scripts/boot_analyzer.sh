#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
LOG_FILE="/cache/boot_analysis.log"
{
    echo "=== Boot Analysis $(date) ===" >> /cache/boot_analysis.log
    echo "Boot completed: $(getprop sys.boot_completed)" >> /cache/boot_analysis.log
    echo "Boot reason: $(getprop ro.boot.bootreason 2>/dev/null || echo 'unknown')" >> /cache/boot_analysis.log
    echo "Kernel: $(cat /proc/version)" >> /cache/boot_analysis.log
    uptime=$(cat /proc/uptime | awk '{print $1}')
    echo "Uptime: ${uptime}s" >> /cache/boot_analysis.log
    echo "=== End Boot Analysis ===" >> /cache/boot_analysis.log
} &