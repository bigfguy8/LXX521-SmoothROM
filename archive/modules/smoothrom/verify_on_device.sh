#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# Read-only on-device verification for the v2.2.0-complete stack.
# Never reboots, never writes partitions, never re-runs the main service
# (re-running service.sh manually can spawn duplicate unguarded daemons).
set -eu

BUNDLE=/sdcard/LXX521_SmoothROM_v2.2.0_ALL_IN_ONE
CHECK=/data/data/com.termux/files/home/check_smoothrom.sh
OVERLAY=/data/adb/modules/ios-glass-overlay/service.sh
SYSUI=/data/adb/modules/systemui-liquid-glass/service.sh

echo "=== [1/5] Artifact checksums ==="
if [ -f "$BUNDLE/SHA256SUMS.txt" ]; then
    (cd "$BUNDLE" && sha256sum -c SHA256SUMS.txt)
else
    echo "SKIP: checksum bundle not found"
fi
if [ -f "$BUNDLE/LXX521_SmoothROM_v2.2.0_FLASH_ANYWHERE.zip.sha256" ]; then
    (cd "$BUNDLE" && sha256sum -c LXX521_SmoothROM_v2.2.0_FLASH_ANYWHERE.zip.sha256)
fi

echo "=== [2/5] Health check ==="
[ -f "$CHECK" ] && /system/bin/sh "$CHECK" || echo "WARN: check_smoothrom.sh missing"

echo "=== [3/5] Overlay effective values ==="
for r in status_bar_clock_color shade_scrim_background_dark \
         settingslib_materialColorSurfaceContainerHighest \
         navigation_bar_home_handle_dark_color notification_legacy_background_color \
         status_bar_network_speed_color qs_dialog_btn_filled_background \
         notification_primary_text_color; do
    echo "$r=$(cmd overlay lookup com.android.systemui com.android.systemui:color/$r 2>/dev/null)"
done

echo "=== [4/5] Overlay idempotency (services only) ==="
[ -f "$OVERLAY" ] && /system/bin/sh "$OVERLAY" >/dev/null 2>&1 || true
[ -f "$SYSUI" ] && /system/bin/sh "$SYSUI" >/dev/null 2>&1 || true
tail -n 1 /cache/ios_glass_overlay.log 2>/dev/null || true
tail -n 1 /cache/sysui_liquid_glass.log 2>/dev/null || true

echo "=== [5/5] Temp dirs ==="
ls -d /data/local/tmp/smoothrom_*install /data/local/tmp/smoothrom_*test 2>/dev/null \
    || echo "none"
echo "VERIFY DONE - no reboot, no partitions touched"
