#!/system/bin/sh
# shellcheck shell=sh disable=SC3043

[ -f "${0%/*}/sdk_compat.sh" ] && . "${0%/*}/sdk_compat.sh"
smoothrom_detect_sdk 2>/dev/null || true
[ -f "${0%/*}/tuning_common.sh" ] && . "${0%/*}/tuning_common.sh"

THERMAL_BASE="/sys/class/thermal"
CPU_ZONE=""
if [ -d "$THERMAL_BASE" ]; then
    for zone in "$THERMAL_BASE"/thermal_zone*; do
        if [ -f "$zone/type" ]; then
            type=$(cat "$zone/type" 2>/dev/null || echo "")
            # More specific patterns first to avoid SC2221/SC2222
            case "$type" in
                mtktscpu*|mtk_cpu*|cpu-thermal*|CPU*|cpu*)
                    CPU_ZONE="$zone"; break ;;
            esac
        fi
    done
fi
if [ -n "$CPU_ZONE" ] && [ -d "$CPU_ZONE" ]; then
    smoothrom_write "$CPU_ZONE/trip_point_0_temp" 65000
    smoothrom_write "$CPU_ZONE/trip_point_1_temp" 70000
    smoothrom_log_rotate /cache/thermal.log "[THERMAL] Dynamic zone configured: 65C/70C ($CPU_ZONE, SDK=${SMOOTHROM_SDK:-unknown})"
else
    smoothrom_write /sys/class/thermal/thermal_zone0/trip_point_0_temp 65000
    smoothrom_write /sys/class/thermal/thermal_zone0/trip_point_1_temp 70000
    smoothrom_log_rotate /cache/thermal.log "[THERMAL] zone0 fallback configured"
fi
for gpu in /sys/class/devfreq/*/max_freq; do smoothrom_write "$gpu" 600000000; done
smoothrom_log_rotate /cache/thermal.log "Thermal guard configured"