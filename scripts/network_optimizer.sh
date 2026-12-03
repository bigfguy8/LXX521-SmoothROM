#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
settings put global private_dns_mode hostname 2>/dev/null || true
settings put global private_dns_specifier dns.google 2>/dev/null || true
echo 1 > /proc/sys/net/ipv4/tcp_fastopen 2>/dev/null || true
echo 1 > /proc/sys/net/ipv4/tcp_tw_reuse 2>/dev/null || true
echo 1 > /proc/sys/net/ipv4/tcp_fastopen 2>/dev/null || true
echo 3 > /proc/sys/net/ipv4/tcp_fastopen 2>/dev/null || true
echo bbr > /proc/sys/net/ipv4/tcp_congestion_control 2>/dev/null || true
echo "Network optimizer applied"