#!/system/bin/sh
LOG_FILE="/cache/battery_health.log"
log_battery() {
    cap=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null || echo "0")
    volt=$(cat /sys/class/power_supply/battery/voltage_now 2>/dev/null || echo "0")
    temp=$(cat /sys/class/power_supply/battery/temp 2>/dev/null || echo "0")
    stat=$(cat /sys/class/power_supply/battery/status 2>/dev/null || echo "Unknown")
    cyc=$(cat /sys/class/power_supply/battery/charge_counter 2>/dev/null || echo "0")
    echo "$(date): cap=$cap% volt=$volt temp=$temp status=$status cycles=$cyc" >> /cache/battery_health.log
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
