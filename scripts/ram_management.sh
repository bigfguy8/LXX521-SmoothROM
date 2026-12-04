#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
set -eu
[ -f "${0%/*}/sdk_compat.sh" ] && . "${0%/*}/sdk_compat.sh"
smoothrom_detect_sdk 2>/dev/null || true
[ -f "${0%/*}/tuning_compat.sh" ] && . "${0%/*}/tuning_compat.sh"

LOG=/cache/ram_management.log
log() { smoothrom_log_rotate "$LOG" "[RAM_MGMT] $* (SDK=${SMOOTHROM_SDK:-unknown})"; }

# ZRAM: discover devices, pick lz4 when available, size from total RAM.
# Order matters: reset -> compression -> disksize -> swapon.
TOTAL_KB=$(awk '/MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null || echo 2097152)
case "$TOTAL_KB" in ''|*[!0-9]*) TOTAL_KB=2097152 ;; esac
# Do the multiply in awk: mksh uses 32-bit arithmetic on this device and
# TOTAL_KB * 1024 overflows. Half of RAM, clamped to 512 MiB..6 GiB.
ZRAM_KB=$(( TOTAL_KB / 2 ))
[ "$ZRAM_KB" -gt 6291456 ] && ZRAM_KB=6291456
[ "$ZRAM_KB" -lt 524288 ] && ZRAM_KB=524288
ZRAM_BYTES=$(awk -v k="$ZRAM_KB" 'BEGIN { printf "%.0f", k * 1024 }')

for dev in /sys/block/zram*; do
    [ -d "$dev" ] || continue
    node=/dev/block/$(basename "$dev")
    # A live swap prevents reset/disksize writes — release it first.
    if grep -q "$(basename "$dev")" /proc/swaps 2>/dev/null; then
        swapoff "$node" 2>/dev/null || true
    fi
    smoothrom_write "$dev/reset" 1
    available=$(cat "$dev/comp_algorithm" 2>/dev/null || echo "")
    case "$available" in
        *lz4*) smoothrom_write "$dev/comp_algorithm" lz4 ;;
        *) smoothrom_write "$dev/comp_algorithm" zstd ;;
    esac
    smoothrom_write "$dev/disksize" "$ZRAM_BYTES"
    mkswap "$node" 2>/dev/null || true
    swapon "$node" -p 32767 2>/dev/null || true
    comp=$(cat "$dev/comp_algorithm" 2>/dev/null || echo "")
    comp=$(echo "$comp" | tr ' ' '\n' | grep -o '\[.*\]' | tr -d '[]' || echo lz4)
    log "ZRAM $(basename "$dev"): ${ZRAM_BYTES} bytes, compression $comp"
done

# ZSWAP: keep lz4; z3fold where the kernel exposes it.
if [ -d /sys/module/zswap ]; then
    smoothrom_write /sys/module/zswap/parameters/enabled 1
    smoothrom_write /sys/module/zswap/parameters/compressor lz4
    smoothrom_write /sys/module/zswap/parameters/zpool z3fold
    smoothrom_write /sys/module/zswap/parameters/max_pool_percent 20
    log "ZSWAP: LZ4 + z3fold 20%"
fi

if [ -f /sys/kernel/mm/ksm/run ]; then
    smoothrom_write /sys/kernel/mm/ksm/run 1
    smoothrom_write /sys/kernel/mm/ksm/sleep_millisecs 1000
    smoothrom_write /sys/kernel/mm/ksm/pages_to_scan 100
    log "KSM enabled"
fi

# Swappiness adapts to power state: less flash churn while charging,
# slightly more zram use on battery.
if smoothrom_is_charging; then
    SWAPPINESS=10
else
    SWAPPINESS=20
fi
smoothrom_write /proc/sys/vm/swappiness "$SWAPPINESS"
smoothrom_write /proc/sys/vm/vfs_cache_pressure 50
smoothrom_write /proc/sys/vm/overcommit_memory 1
smoothrom_write /proc/sys/vm/oom_kill_allocating_task 0
log "swappiness=$SWAPPINESS (charging-aware)"

if [ -f /sys/module/lowmemorykiller/parameters/adj ]; then
    smoothrom_write /sys/module/lowmemorykiller/parameters/adj "0,100,200,300,400,900"
    smoothrom_write /sys/module/lowmemorykiller/parameters/minfree "32768,49152,65536,81920,114688,147456"
    log "LMKD conservative"
fi

# cpufreq: discover policies and their governor tuning dirs. MT6878 exposes
# only rate_limit_us; newer kernels (incl. Android 16) expose sugov_ext /
# up/down rate limits — all handled without hardcoded paths.
for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
    smoothrom_write "$cpu" schedutil
done
for g in $(smoothrom_governor_dirs); do
    smoothrom_write "$g/rate_limit_us" 1000
    smoothrom_write "$g/up_rate_limit_us" 500000
    smoothrom_write "$g/down_rate_limit_us" 2000000
    smoothrom_write "$g/iowait_boost_enable" 0
done
log "cpufreq governor tuned on $(smoothrom_policies | wc -l | tr -d ' ') policies"

# Boost headroom where the kernel exposes cpu_boost.
smoothrom_write /sys/module/cpu_boost/parameters/enabled 0
smoothrom_write /sys/module/cpu_boost/parameters/input_boost_enabled 0

# I/O: pick a sane scheduler per physical queue, skip loop/dm/zram/ram disks.
for q in /sys/block/*/queue; do
    [ -f "$q/scheduler" ] || continue
    sched=$(smoothrom_io_scheduler "$q")
    [ -n "$sched" ] || continue
    current=$(cat "$q/scheduler" 2>/dev/null || echo "")
    case "$current" in
        *"[$sched]"*) ;;
        *) smoothrom_write "$q/scheduler" "$sched" ;;
    esac
    smoothrom_write "$q/read_ahead_kb" 256
    smoothrom_write "$q/nr_requests" 64
done
log "I/O queues tuned (bfq/mq-deadline where available)"

smoothrom_write /sys/module/cpuidle/parameters/enable 1
smoothrom_write /sys/module/cpuidle/parameters/teo_idle_time_us 10000
smoothrom_write /sys/module/wakelock/parameters/blocklist "*.backup;*.google*;*analytics*;*metrics*;*crash*;*tombstone*"
log "RAM management applied"
