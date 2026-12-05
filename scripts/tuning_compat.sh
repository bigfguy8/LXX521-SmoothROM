#!/system/bin/sh
# shellcheck shell=sh disable=SC3043,SC2046,SC2086,SC2155
# SmoothROM dynamic MT6878 tuning + log-rotation helpers.
# No hardcoded cluster paths: everything is discovered at runtime.
# Safe to source from scripts running under /system/bin/sh (mksh on Android).

# Emit discovered cpufreq policy directories (those with scaling_max_freq).
smoothrom_policies() {
    for _sr_p in /sys/devices/system/cpu/cpufreq/policy*; do
        [ -f "$_sr_p/scaling_max_freq" ] || continue
        echo "$_sr_p"
    done
}

# Emit per-policy governor tuning dirs (schedutil / sugov_ext / legacy global).
smoothrom_governor_dirs() {
    for _sr_p in /sys/devices/system/cpu/cpufreq/policy*; do
        for _sr_g in "$_sr_p"/schedutil "$_sr_p"/sugov_ext; do
            [ -d "$_sr_g" ] && echo "$_sr_g"
        done
    done
    for _sr_g in /sys/devices/system/cpu/cpufreq/schedutil /sys/devices/system/cpu/cpufreq/sugov_ext; do
        [ -d "$_sr_g" ] && echo "$_sr_g"
    done
}

# Write a value only when the sysfs node exists. Never fails the caller.
# Android 16 (SDK 36+) may rename or remove MT6878 sysfs/proc nodes and enforce
# stricter SELinux: a missing or denied node is an intentional safe no-op.
smoothrom_write() {
    _sr_path=$1
    _sr_val=$2
    [ -f "$_sr_path" ] || return 0
    printf '%s\n' "$_sr_val" > "$_sr_path" 2>/dev/null || true
}

# Charging state: battery status Charging/Full or any power-supply online=1.
smoothrom_is_charging() {
    _sr_status=$(cat /sys/class/power_supply/battery/status 2>/dev/null || echo "")
    case "$_sr_status" in
        Charging|Full) return 0 ;;
    esac
    for _sr_p in /sys/class/power_supply/*/online; do
        [ -f "$_sr_p" ] || continue
        [ "$(cat "$_sr_p" 2>/dev/null)" = "1" ] && return 0
    done
    return 1
}

# Hottest CPU thermal zone temperature in millidegrees (0 when none/unreadable).
smoothrom_max_cpu_temp_mc() {
    _sr_max=0
    for _sr_z in /sys/class/thermal/thermal_zone*; do
        [ -f "$_sr_z/type" ] || continue
        _sr_type=$(cat "$_sr_z/type" 2>/dev/null || echo "")
        case "$_sr_type" in
            *cpu*|*CPU*) ;;
            *) continue ;;
        esac
        [ -f "$_sr_z/temp" ] || continue
        _sr_t=$(cat "$_sr_z/temp" 2>/dev/null || echo 0)
        case "$_sr_t" in ''|*[!0-9]*) continue ;; esac
        [ "$_sr_t" -gt "$_sr_max" ] && _sr_max=$_sr_t
    done
    echo "$_sr_max"
}

# Pick a sane I/O scheduler for a physical queue; skip loop/dm/zram/ram disks.
smoothrom_io_scheduler() {
    _sr_q=$1
    _sr_dev=$(basename "$(dirname "$_sr_q")")
    case "$_sr_dev" in
        loop*|dm-*|zram*|null*|ram*|mmcblk*boot*) echo ""; return 0 ;;
    esac
    _sr_avail=$(cat "$_sr_q/scheduler" 2>/dev/null || echo "")
    case "$_sr_avail" in
        *bfq*) echo bfq ;;
        *mq-deadline*) echo mq-deadline ;;
        *) echo "" ;;
    esac
}

# Append a line to a log, rotating at SMOOTHROM_LOG_MAX_BYTES (default 256 KiB).
# Keeps one .1 generation; older data is dropped so /cache never fills up.
smoothrom_log_rotate() {
    _sr_file=$1
    shift
    _sr_line="$*"
    [ -n "$_sr_file" ] || return 0
    _sr_max=${SMOOTHROM_LOG_MAX_BYTES:-262144}
    case "$_sr_max" in ''|*[!0-9]*) _sr_max=262144 ;; esac
    if [ -f "$_sr_file" ]; then
        _sr_sz=$(wc -c < "$_sr_file" 2>/dev/null || echo 0)
        case "$_sr_sz" in ''|*[!0-9]*) _sr_sz=0 ;; esac
        if [ "$_sr_sz" -ge "$_sr_max" ]; then
            rm -f "$_sr_file.2" 2>/dev/null || true
            [ -f "$_sr_file.1" ] && mv "$_sr_file.1" "$_sr_file.2" 2>/dev/null || true
            mv "$_sr_file" "$_sr_file.1" 2>/dev/null || true
            : > "$_sr_file" 2>/dev/null || true
        fi
    fi
    echo "$_sr_line" >> "$_sr_file" 2>/dev/null || true
}
