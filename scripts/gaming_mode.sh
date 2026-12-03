#!/system/bin/sh
# shellcheck shell=sh disable=SC3043,SC2046,SC2086
# Gaming Mode - CPU/GPU max performance, thermal override
# Usage: gaming_mode.sh {on|off|toggle|status}
# Designed to be called from service.sh (on boot) or manually via adb/termux

set -eu

MODE_FILE="/data/local/tmp/gaming_mode"
LOG_FILE="/cache/gaming_mode.log"

log() {
    echo "$(date): [GAMING_MODE] $*" | tee -a "$LOG_FILE"
}

apply_performance() {
    log "Applying performance profile"
    for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
        echo performance > "$cpu" 2>/dev/null || true
    done
    for gpu in /sys/class/devfreq/*/governor; do
        echo performance > "$gpu" 2>/dev/null || true
    done
    for gpu in /sys/class/devfreq/*/max_freq; do
        echo 900000000 > "$gpu" 2>/dev/null || true
    done
    echo 1 > /sys/module/cpu_boost/parameters/enabled 2>/dev/null || true
    echo 1 > /sys/module/cpu_boost/parameters/input_boost_enabled 2>/dev/null || true
    echo 80000 > /sys/class/thermal/thermal_zone0/trip_point_0_temp 2>/dev/null || true
    echo 85000 > /sys/class/thermal/thermal_zone0/trip_point_1_temp 2>/dev/null || true
    echo 1 > /proc/sys/kernel/sched_child_runs_first 2>/dev/null || true
    echo 0 > /proc/sys/kernel/sched_autogroup_enabled 2>/dev/null || true
}

apply_balanced() {
    log "Applying balanced profile"
    for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
        echo schedutil > "$cpu" 2>/dev/null || true
    done
    for gpu in /sys/class/devfreq/*/governor; do
        echo simple_ondemand > "$gpu" 2>/dev/null || true
    done
    for gpu in /sys/class/devfreq/*/max_freq; do
        echo 600000000 > "$gpu" 2>/dev/null || true
    done
    echo 0 > /sys/module/cpu_boost/parameters/enabled 2>/dev/null || true
    echo 0 > /sys/module/cpu_boost/parameters/input_boost_enabled 2>/dev/null || true
    echo 65000 > /sys/class/thermal/thermal_zone0/trip_point_0_temp 2>/dev/null || true
    echo 70000 > /sys/class/thermal/thermal_zone0/trip_point_1_temp 2>/dev/null || true
    echo 0 > /proc/sys/kernel/sched_child_runs_first 2>/dev/null || true
    echo 1 > /proc/sys/kernel/sched_autogroup_enabled 2>/dev/null || true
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