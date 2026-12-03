#!/system/bin/sh
MODE_FILE="/data/local/tmp/gaming_mode"
case "${1:-toggle}" in
    on|enable)
        for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do echo performance > "$cpu" 2>/dev/null || true; done
        for gpu in /sys/class/devfreq/*/governor; do echo performance > "$gpu" 2>/dev/null || true; done
        for gpu in /sys/class/devfreq/*/max_freq; do echo 900000000 > "$gpu" 2>/dev/null || true; done
        echo 1 > /sys/module/cpu_boost/parameters/enabled 2>/dev/null || true
        echo 1 > /sys/module/cpu_boost/parameters/input_boost_enabled 2>/dev/null || true
        echo 80000 > /sys/class/thermal/thermal_zone0/trip_point_0_temp 2>/dev/null || true
        echo 85000 > /sys/class/thermal/thermal_zone0/trip_point_1_temp 2>/dev/null || true
        echo "enabled" > /data/local/tmp/gaming_mode
        echo "Gaming mode ENABLED"
        ;;
    off|disable)
        for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do echo schedutil > "$cpu" 2>/dev/null || true; done
        for gpu in /sys/class/devfreq/*/governor; do echo simple_ondemand > "$gpu" 2>/dev/null || true; done
        for gpu in /sys/class/devfreq/*/max_freq; do echo 600000000 > "$gpu" 2>/dev/null || true; done
        echo 0 > /sys/module/cpu_boost/parameters/enabled 2>/dev/null || true
        echo 0 > /sys/module/cpu_boost/parameters/input_boost_enabled 2>/dev/null || true
        echo 65000 > /sys/class/thermal/thermal_zone0/trip_point_0_temp 2>/dev/null || true
        echo 70000 > /sys/class/thermal/thermal_zone0/trip_point_1_temp 2>/dev/null || true
        echo "disabled" > /data/local/tmp/gaming_mode
        echo "Gaming mode DISABLED"
        ;;
    status) [ -f /data/local/tmp/gaming_mode ] && [ "$(cat /data/local/tmp/gaming_mode)" = "enabled" ] && echo "ENABLED" || echo "DISABLED" ;;
    toggle) [ -f /data/local/tmp/gaming_mode ] && [ "$(cat /data/local/tmp/gaming_mode)" = "enabled" ] && $0 off || $0 on ;;
    *) echo "Usage: $0 {on|off|toggle|status}"; exit 1 ;;
esac
