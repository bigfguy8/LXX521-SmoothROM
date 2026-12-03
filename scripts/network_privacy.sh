#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
set -eu
log() { echo "[NET_PRIVACY] $*"; }
settings put global private_dns_mode hostname 2>/dev/null || true
settings put global private_dns_specifier dns.google 2>/dev/null || true
settings put global captive_portal_detection_enabled 0 2>/dev/null || true
settings put global captive_portal_mode 0 2>/dev/null || true
settings put global wifi_scan_always_enabled 0 2>/dev/null || true
settings put global bluetooth_scan_always_enabled 0 2>/dev/null || true
settings put global nearby_scanning_enabled 0 2>/dev/null || true
settings put global ble_scan_always_enabled 0 2>/dev/null || true
settings put secure location_mode 0 2>/dev/null || true
settings put secure wifi_scan_always_enabled 0 2>/dev/null || true
settings put secure bluetooth_scan_always_enabled 0 2>/dev/null || true
settings put global captive_portal_detection_enabled 0 2>/dev/null || true
settings put global private_dns_mode hostname 2>/dev/null || true
settings put global private_dns_specifier dns.google 2>/dev/null || true
settings put global captive_portal_mode 0 2>/dev/null || true
log "Network privacy configured"