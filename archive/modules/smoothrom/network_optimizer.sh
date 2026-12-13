#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
# Network speed / DNS optimizer. All writes are guarded (missing sysfs nodes
# are skipped) and DNS provider is user-selectable.

[ -f "${0%/*}/sdk_compat.sh" ] && . "${0%/*}/sdk_compat.sh"
smoothrom_detect_sdk 2>/dev/null || true
[ -f "${0%/*}/tuning_common.sh" ] && . "${0%/*}/tuning_common.sh"
[ -f "${0%/*}/network_common.sh" ] && . "${0%/*}/network_common.sh"

LOG=/cache/network_optimizer.log
log() { smoothrom_log_rotate "$LOG" "[NET_OPT] $* (SDK=${SMOOTHROM_SDK:-unknown})"; }

# DNS (google default; override with /data/local/tmp/smoothrom_dns_provider).
DNS_PROVIDER=$(smoothrom_dns_apply)
log "DNS provider=$DNS_PROVIDER"

# TCP congestion: BBR only when the kernel actually offers it, else cubic.
CC=$(smoothrom_tcp_congestion)
smoothrom_write /proc/sys/net/ipv4/tcp_congestion_control "$CC"
log "tcp_congestion_control=$CC"

# Throughput / latency knobs. tcp_fastopen=3 enables client+server TFO.
smoothrom_write /proc/sys/net/ipv4/tcp_fastopen 3
smoothrom_write /proc/sys/net/ipv4/tcp_tw_reuse 1
smoothrom_write /proc/sys/net/ipv4/tcp_window_scaling 1
smoothrom_write /proc/sys/net/ipv4/tcp_slow_start_after_idle 0
smoothrom_write /proc/sys/net/core/netdev_max_backlog 4096

# Socket buffers: raise only if the current max is below target (16 MiB).
for p in /proc/sys/net/core/rmem_max /proc/sys/net/core/wmem_max; do
    [ -f "$p" ] || continue
    cur=$(cat "$p" 2>/dev/null || echo 0)
    case "$cur" in ''|*[!0-9]*) cur=0 ;; esac
    [ "$cur" -lt 16777216 ] && smoothrom_write "$p" 16777216
done
smoothrom_write /proc/sys/net/ipv4/tcp_rmem "2097152 6291456 16777216"
smoothrom_write /proc/sys/net/ipv4/tcp_wmem "512000 2097152 16777216"

log "tcp_fastopen=3 tw_reuse=1 buffers<=16MiB applied"
