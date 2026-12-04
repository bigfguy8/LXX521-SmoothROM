#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# Thermal monitor: logs all thermal zones with size-capped rotation and adds
# charging-state awareness. Charging + CPU below the safe threshold means the
# big-cluster cap may relax (handled by display_freq_cap.sh); hot silicon keeps
# the conservative cap and thermal trip points.

[ -f "${0%/*}/sdk_compat.sh" ] && . "${0%/*}/sdk_compat.sh"
smoothrom_detect_sdk 2>/dev/null || true
[ -f "${0%/*}/tuning_compat.sh" ] && . "${0%/*}/tuning_compat.sh"

THERMAL_BASE=/sys/class/thermal
LOG=/cache/thermal.log
SAFE_TEMP_MC=${SMOOTHROM_SAFE_TEMP_MC:-45000}

CPU_ZONE=""
for zone in "$THERMAL_BASE"/thermal_zone*; do
    [ -f "$zone/type" ] || continue
    type=$(cat "$zone/type" 2>/dev/null || echo "")
    case "$type" in
        mtktscpu*|mtk_cpu*|cpu-thermal*|CPU*|cpu*) CPU_ZONE="$zone"; break ;;
    esac
done

if [ -n "$CPU_ZONE" ] && [ -d "$CPU_ZONE" ]; then
    smoothrom_write "$CPU_ZONE/trip_point_0_temp" 65000
    smoothrom_write "$CPU_ZONE/trip_point_1_temp" 70000
    smoothrom_log_rotate "$LOG" "$(date): [THERMAL] Dynamic zone configured: 65C/70C ($CPU_ZONE, SDK=${SMOOTHROM_SDK:-unknown})"
else
    smoothrom_write /sys/class/thermal/thermal_zone0/trip_point_0_temp 65000
    smoothrom_write /sys/class/thermal/thermal_zone0/trip_point_1_temp 70000
    smoothrom_log_rotate "$LOG" "$(date): [THERMAL] zone0 fallback configured"
fi

STATE=""
(
    while true; do
        for zone in "$THERMAL_BASE"/thermal_zone*/temp; do
            [ -f "$zone" ] || continue
            zname=$(basename "$(dirname "$zone")")
            ztype=$(cat "$(dirname "$zone")/type" 2>/dev/null || echo "unknown")
            smoothrom_log_rotate "$LOG" "$(date): $zname ($ztype): $(cat "$zone" 2>/dev/null)mc"
        done

        max=$(smoothrom_max_cpu_temp_mc)
        if smoothrom_is_charging; then
            if [ "$max" -lt "$SAFE_TEMP_MC" ]; then
                NEW=CHARGING_COOL
            else
                NEW=CHARGING_HOT
            fi
        else
            NEW=BATTERY
        fi

        if [ "$NEW" != "$STATE" ]; then
            case "$NEW" in
                CHARGING_COOL)
                    smoothrom_log_rotate "$LOG" "$(date): [THERMAL] charging + CPU ${max}mc < ${SAFE_TEMP_MC}mc -> cap may relax"
                    ;;
                CHARGING_HOT)
                    smoothrom_log_rotate "$LOG" "$(date): [THERMAL] charging + CPU ${max}mc >= ${SAFE_TEMP_MC}mc -> thermal guard active, cap retained"
                    ;;
                BATTERY)
                    smoothrom_log_rotate "$LOG" "$(date): [THERMAL] on battery, normal cap policy"
                    ;;
            esac
            STATE="$NEW"
        fi
        sleep 60
    done
) &
