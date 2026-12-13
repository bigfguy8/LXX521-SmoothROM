#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
set -eu
[ -f "${0%/*}/sdk_compat.sh" ] && . "${0%/*}/sdk_compat.sh"
smoothrom_detect_sdk 2>/dev/null || true
[ -f "${0%/*}/tuning_common.sh" ] && . "${0%/*}/tuning_common.sh"
[ -f "${0%/*}/network_common.sh" ] && . "${0%/*}/network_common.sh"
LOG=/cache/network_privacy.log
log() { smoothrom_log_rotate "$LOG" "[NET_PRIVACY] $* (SDK=${SMOOTHROM_SDK:-unknown})"; }

# Share the user-selected DNS provider with network_optimizer.sh.
DNS_PROVIDER=$(smoothrom_dns_apply)
settings put global captive_portal_detection_enabled 0 2>/dev/null || true
settings put global captive_portal_mode 0 2>/dev/null || true
settings put global wifi_scan_always_enabled 0 2>/dev/null || true
settings put global bluetooth_scan_always_enabled 0 2>/dev/null || true
settings put global nearby_scanning_enabled 0 2>/dev/null || true
settings put global ble_scan_always_enabled 0 2>/dev/null || true
# location_mode was deprecated after Android 15; skip on SDK 36+.
if [ "${SMOOTHROM_SDK36:-0}" != "1" ]; then
    settings put secure location_mode 0 2>/dev/null || true
fi
settings put secure wifi_scan_always_enabled 0 2>/dev/null || true
settings put secure bluetooth_scan_always_enabled 0 2>/dev/null || true
log "DNS provider=$DNS_PROVIDER, scanning/captive portal disabled"
