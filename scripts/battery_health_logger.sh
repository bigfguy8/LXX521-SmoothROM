#!/system/bin/sh
# shellcheck shell=sh disable=SC3043,SC2154
LOG_FILE="/cache/battery_health.log"
log_battery() {
    local cap=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null || echo "0")
    local volt=$(cat /sys/class/power_supply/battery/voltage_now 2>/dev/null || echo "0")
    local temp=$(cat /sys/class/power_supply/battery/temp 2>/dev/null || echo "0")
    local stat=$(cat /sys/class/power_supply/battery/status 2>/dev/null || echo "Unknown")
    local cyc=$(cat /sys/class/power_supply/battery/charge_counter 2>/dev/null || echo "0")
    echo "$(date): cap=$cap% volt=$volt temp=$temp status=$stat cycles=$cyc" >> /cache/battery_health.log
}
while true; do
    log_battery
    sleep 300
done &