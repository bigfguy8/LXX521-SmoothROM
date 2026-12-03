#!/system/bin/sh
# Gaming Mode v2.1 - CPU/GPU max performance, thermal override
set -eu
log() { echo "[GAMING_MODE] $*"; }
for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do echo performance > "$cpu" 2>/dev/null || true; done
for gpu in /sys/class/devfreq/*/governor; do echo performance > "$gpu" 2>/dev/null || true; done
for gpu in /sys/class/devfreq/*/max_freq; do echo 900000000 > "$gpu" 2>/dev/null || true; done
echo 1 > /sys/module/cpu_boost/parameters/enabled 2>/dev/null || true
echo 1 > /sys/module/cpu_boost/parameters/input_boost_enabled 2>/dev/null || true
echo 80000 > /sys/class/thermal/thermal_zone0/trip_point_0_temp 2>/dev/null || true
echo 85000 > /sys/class/thermal/thermal_zone0/trip_point_1_temp 2>/dev/null || true
echo 1 > /sys/module/cpu_boost/parameters/enabled 2>/dev/null || true
echo 1 > /sys/module/cpu_boost/parameters/input_boost_enabled 2>/dev/null || true
echo 1 > /proc/sys/kernel/sched_child_runs_first 2>/dev/null || true
echo 0 > /proc/sys/kernel/sched_autogroup_enabled 2>/dev/null || true
echo 80000 > /sys/class/thermal/thermal_zone0/trip_point_0_temp 2>/dev/null || true
echo 85000 > /sys/class/thermal/thermal_zone0/trip_point_1_temp 2>/dev/null || true
echo "[GAMING_MODE] Gaming mode activated - Performance mode enabled"
