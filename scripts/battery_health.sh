#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
set -eu
[ -f "${0%/*}/tuning_compat.sh" ] && . "${0%/*}/tuning_compat.sh"
LOG_FILE=/cache/battery_health.log

log_battery() {
    local capacity voltage temp status cycles
    capacity=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null || echo "0")
    voltage=$(cat /sys/class/power_supply/battery/voltage_now 2>/dev/null || echo "0")
    temp=$(cat /sys/class/power_supply/battery/temp 2>/dev/null || echo "0")
    status=$(cat /sys/class/power_supply/battery/status 2>/dev/null || echo "Unknown")
    cycles=$(cat /sys/class/power_supply/battery/charge_counter 2>/dev/null || echo "0")
    smoothrom_log_rotate "$LOG_FILE" "$(date): cap=$capacity% volt=$voltage temp=$temp status=$status cycles=$cycles"
}

while true; do
    log_battery
    sleep 300
done &
