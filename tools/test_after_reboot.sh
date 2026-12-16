#!/usr/bin/env sh
# Test script to verify SmoothROM srom300_* overlays after reboot

echo "=== PRE-REBOOT STATE ==="
echo "Overlay count: $(adb shell su -c "cmd overlay list | grep -c srom300_" 2>/dev/null)"
echo "Dynamic palette: $(adb shell su -c "cmd overlay list | grep -E 'com.android.systemui:(neutral|accent|dynamic)'" 2>/dev/null)"
echo ""

echo "=== REBOOTING DEVICE ==="
adb reboot

echo "Waiting for device to come back online..."
# Wait for device to be ready (POSIX sh, no bash brace expansion).
i=0
while [ "$i" -lt 60 ]; do
    if adb get-state 2>/dev/null | grep -q "device"; then
        sleep 5  # Extra wait for boot completion
        break
    fi
    sleep 2
    i=$((i + 1))
    printf '.'
done
echo ""

echo "=== POST-REBOOT STATE ==="
echo "Overlay count: $(adb shell su -c "cmd overlay list | grep -c srom300_" 2>/dev/null)"
echo "Dynamic palette: $(adb shell su -c "cmd overlay list | grep -E 'com.android.systemui:(neutral|accent|dynamic)'" 2>/dev/null)"

echo ""
echo "=== OVERLAY VALUES ==="
for res in "system_primary_light" "system_primary_dark" "shade_scrim_background_dark" "notification_ripple_tinted_color" "qs_tile_ripple_color" "bouncer_password_focus_color" "brightness_slider_overlay_color"; do
    printf '%s' "--- $res --- "
    adb shell su -c "cmd overlay lookup android android:color/$res 2>&1; cmd overlay lookup com.android.systemui com.android.systemui:color/$res 2>&1" | grep -E '^#' | head -1
done

echo ""
echo "=== Dynamic Palette Status ==="
adb shell su -c "cmd overlay list | grep -E 'com.android.systemui:(neutral|accent|dynamic)'" 2>/dev/null

echo ""
echo "=== Log Check ==="
adb shell su -c "cat /cache/smoothrom_v300_allinone.log 2>/dev/null | tail -5"
