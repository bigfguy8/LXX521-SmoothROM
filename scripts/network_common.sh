#!/system/bin/sh
# shellcheck shell=sh disable=SC3043,SC2046,SC2086
# Shared network helpers for SmoothROM LXX521.
# DNS provider is user-selectable via /data/local/tmp/smoothrom_dns_provider
# (one word: google | cloudflare | quad9 | off). Default: google.

smoothrom_dns_provider() {
    _sr_conf=/data/local/tmp/smoothrom_dns_provider
    _sr_p=google
    if [ -f "$_sr_conf" ]; then
        _sr_v=$(cat "$_sr_conf" 2>/dev/null | tr -d '\r\n ')
        case "$_sr_v" in
            google|cloudflare|quad9|off) _sr_p=$_sr_v ;;
        esac
    fi
    echo "$_sr_p"
}

smoothrom_dns_apply() {
    _sr_p=$(smoothrom_dns_provider)
    case "$_sr_p" in
        cloudflare)
            settings put global private_dns_mode hostname 2>/dev/null || true
            settings put global private_dns_specifier 1dot1dot1dot1.cloudflare-dns.com 2>/dev/null || true
            ;;
        quad9)
            settings put global private_dns_mode hostname 2>/dev/null || true
            settings put global private_dns_specifier dns.quad9.net 2>/dev/null || true
            ;;
        off)
            settings put global private_dns_mode off 2>/dev/null || true
            ;;
        *)
            settings put global private_dns_mode hostname 2>/dev/null || true
            settings put global private_dns_specifier dns.google 2>/dev/null || true
            ;;
    esac
    echo "$_sr_p"
}

# Prefer BBR when the kernel offers it; otherwise keep the current/cubic default.
smoothrom_tcp_congestion() {
    _sr_avail=""
    [ -f /proc/sys/net/ipv4/tcp_available_congestion_control ] && \
        _sr_avail=$(cat /proc/sys/net/ipv4/tcp_available_congestion_control 2>/dev/null || echo "")
    case " $_sr_avail " in
        *" bbr "*) echo bbr ;;
        *) echo cubic ;;
    esac
}
