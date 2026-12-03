#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
set -eu
LOG_FILE="/cache/battery_health.log"
log_battery() {
    local capacity=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null || echo "0")
    local voltage=$(cat /sys/class/power_supply/battery/voltage_now 2>/dev/null || echo "0")
    local temp=$(cat /sys/class/power_supply/battery/temp 2>/dev/null || echo "0")
    local status=$(cat /sys/class/power_supply/battery/status 2>/dev/null || echo "Unknown")
    local cycles=$(cat /sys/class/power_supply/battery/charge_counter 2>/dev/null || echo "0")
    echo "$(date): cap=$capacity% volt=$voltage temp=$temp status=$status cycles=$cycles" >> /cache/battery_health.log
}
while true; do
    cap=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null || echo "0")
    volt=$(cat /sys/class/power_supply/battery/voltage_now 2>/dev/null || echo "0")
    temp=$(cat /sys/class/power_supply/battery/temp 2>/dev/null || echo "0")
    stat=$(cat /sys/class/power_supply/battery/status 2>/dev/null || echo "Unknown")
    cyc=$(cat /sys/class/power_supply/battery/charge_counter 2>/dev/null || echo "0")
    echo "$(date): cap=$cap% volt=$volt temp=$temp status=$status cycles=$cyc" >> /cache/battery_health.log
    sleep 300
done &
