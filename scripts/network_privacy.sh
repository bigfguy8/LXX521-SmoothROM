#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
set -eu
# SDK detection (inherited from service.sh; re-detected on direct launch).
[ -f "${0%/*}/sdk_compat.sh" ] && . "${0%/*}/sdk_compat.sh"
smoothrom_detect_sdk 2>/dev/null || SMOOTHROM_SDK=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)
log() { echo "[NET_PRIVACY] SDK=$SMOOTHROM_SDK $*"; }
settings put global private_dns_mode hostname 2>/dev/null || true
settings put global private_dns_specifier dns.google 2>/dev/null || true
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
settings put global captive_portal_detection_enabled 0 2>/dev/null || true
settings put global private_dns_mode hostname 2>/dev/null || true
settings put global private_dns_specifier dns.google 2>/dev/null || true
settings put global captive_portal_mode 0 2>/dev/null || true
log "Network privacy configured"