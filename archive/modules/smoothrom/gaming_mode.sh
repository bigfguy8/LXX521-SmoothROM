#!/system/bin/sh
# shellcheck shell=sh disable=SC3043,SC2046,SC2086
# Gaming Mode - CPU/GPU max performance, thermal override
# Usage: gaming_mode.sh {on|off|toggle|status}
# Designed to be called from service.sh (on boot) or manually via adb/termux

set -eu

[ -f "${0%/*}/sdk_compat.sh" ] && . "${0%/*}/sdk_compat.sh"
smoothrom_detect_sdk 2>/dev/null || true
[ -f "${0%/*}/tuning_common.sh" ] && . "${0%/*}/tuning_common.sh"

MODE_FILE="/data/local/tmp/gaming_mode"
LOG_FILE="/cache/gaming_mode.log"
THERMAL_BASE="/sys/class/thermal"

log() {
    line="$(date): [GAMING_MODE] $* (SDK=${SMOOTHROM_SDK:-unknown})"
    echo "$line"
    smoothrom_log_rotate "$LOG_FILE" "$line"
}

apply_performance() {
    log "Applying performance profile"
    for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
        smoothrom_write "$cpu" performance
    done
    for g in $(smoothrom_governor_dirs); do
        smoothrom_write "$g/rate_limit_us" 200
        smoothrom_write "$g/up_rate_limit_us" 100000
        smoothrom_write "$g/iowait_boost_enable" 1
    done
    for gpu in /sys/class/devfreq/*/governor; do smoothrom_write "$gpu" performance; done
    for gpu in /sys/class/devfreq/*/max_freq; do smoothrom_write "$gpu" 900000000; done
    smoothrom_write /sys/module/cpu_boost/parameters/enabled 1
    smoothrom_write /sys/module/cpu_boost/parameters/input_boost_enabled 1
    for zone in "$THERMAL_BASE"/thermal_zone*; do
        case "$(cat "$zone/type" 2>/dev/null || echo '')" in
            *cpu*|*CPU*) smoothrom_write "$zone/trip_point_0_temp" 80000; smoothrom_write "$zone/trip_point_1_temp" 85000 ;;
        esac
    done
    smoothrom_write /proc/sys/kernel/sched_child_runs_first 1
    smoothrom_write /proc/sys/kernel/sched_autogroup_enabled 0
}

apply_balanced() {
    log "Applying balanced profile"
    for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do smoothrom_write "$cpu" schedutil; done
    for g in $(smoothrom_governor_dirs); do
        smoothrom_write "$g/rate_limit_us" 1000
        smoothrom_write "$g/up_rate_limit_us" 500000
        smoothrom_write "$g/down_rate_limit_us" 2000000
        smoothrom_write "$g/iowait_boost_enable" 0
    done
    for gpu in /sys/class/devfreq/*/governor; do smoothrom_write "$gpu" simple_ondemand; done
    for gpu in /sys/class/devfreq/*/max_freq; do smoothrom_write "$gpu" 600000000; done
    smoothrom_write /sys/module/cpu_boost/parameters/enabled 0
    smoothrom_write /sys/module/cpu_boost/parameters/input_boost_enabled 0
    for zone in "$THERMAL_BASE"/thermal_zone*; do
        case "$(cat "$zone/type" 2>/dev/null || echo '')" in
            *cpu*|*CPU*) smoothrom_write "$zone/trip_point_0_temp" 65000; smoothrom_write "$zone/trip_point_1_temp" 70000 ;;
        esac
    done
    smoothrom_write /proc/sys/kernel/sched_child_runs_first 0
    smoothrom_write /proc/sys/kernel/sched_autogroup_enabled 1
}

mode_on() {
    apply_performance
    echo "enabled" > "$MODE_FILE"
    log "Gaming mode ENABLED"
}

mode_off() {
    apply_balanced
    echo "disabled" > "$MODE_FILE"
    log "Gaming mode DISABLED"
}

mode_status() {
    if [ -f "$MODE_FILE" ] && [ "$(cat "$MODE_FILE" 2>/dev/null)" = "enabled" ]; then
        echo "ENABLED"
    else
        echo "DISABLED"
    fi
}

mode_toggle() {
    if [ "$(mode_status)" = "ENABLED" ]; then
        mode_off
    else
        mode_on
    fi
}

case "${1:-toggle}" in
    on|enable)
        mode_on
        ;;
    off|disable)
        mode_off
        ;;
    status)
        mode_status
        ;;
    toggle)
        mode_toggle
        ;;
    *)
        echo "Usage: $0 {on|off|toggle|status}"
        exit 1
        ;;
esac