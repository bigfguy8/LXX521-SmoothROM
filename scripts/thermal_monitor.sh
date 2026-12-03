#!/system/bin/sh
# shellcheck shell=sh disable=SC3043

THERMAL_BASE="/sys/class/thermal"
CPU_ZONE=""
if [ -d "$THERMAL_BASE" ]; then
    for zone in "$THERMAL_BASE"/thermal_zone*; do
        if [ -f "$zone/type" ]; then
            type=$(cat "$zone/type" 2>/dev/null || echo "")
            case "$type" in
                mtktscpu*|mtk_cpu*|cpu-thermal*|CPU*|cpu*)
                    CPU_ZONE="$zone"; break ;;
            esac
        fi
    done
fi
if [ -n "$CPU_ZONE" ] && [ -d "$CPU_ZONE" ]; then
    [ -f "$CPU_ZONE/trip_point_0_temp" ] && echo 65000 > "$CPU_ZONE/trip_point_0_temp" 2>/dev/null || true
    [ -f "$CPU_ZONE/trip_point_1_temp" ] && echo 70000 > "$CPU_ZONE/trip_point_1_temp" 2>/dev/null || true
    echo "[THERMAL] Dynamic zone configured: 65°C/70°C"
else
    [ -f /sys/class/thermal/thermal_zone0/trip_point_0_temp ] && echo 65000 > /sys/class/thermal/thermal_zone0/trip_point_0_temp 2>/dev/null || true
    [ -f /sys/class/thermal/thermal_zone0/trip_point_1_temp ] && echo 70000 > /sys/class/thermal/thermal_zone0/trip_point_1_temp 2>/dev/null || true
fi
(
    while true; do
        for zone in /sys/class/thermal/thermal_zone*/temp; do
            [ -f "$zone" ] && echo "$(date): $(basename "$(dirname "$zone")"): $(cat "$zone" 2>/dev/null)mc" >> /cache/thermal.log
        done
        sleep 60
    done
) &