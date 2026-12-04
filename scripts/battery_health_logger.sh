#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
[ -f "${0%/*}/tuning_compat.sh" ] && . "${0%/*}/tuning_compat.sh"
LOG_FILE="/cache/battery_health.log"
log_battery() {
    local cap volt temp stat cyc
    cap=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null || echo "0")
    volt=$(cat /sys/class/power_supply/battery/voltage_now 2>/dev/null || echo "0")
    temp=$(cat /sys/class/power_supply/battery/temp 2>/dev/null || echo "0")
    stat=$(cat /sys/class/power_supply/battery/status 2>/dev/null || echo "Unknown")
    cyc=$(cat /sys/class/power_supply/battery/charge_counter 2>/dev/null || echo "0")
    smoothrom_log_rotate "$LOG_FILE" "$(date): cap=$cap% volt=$volt temp=$temp status=$stat cycles=$cyc"
}
while true; do
    log_battery
    sleep 300
done &
