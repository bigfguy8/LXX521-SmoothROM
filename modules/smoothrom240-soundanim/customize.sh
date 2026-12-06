#!/system/bin/sh
# KernelSU installer hook for SmoothROM v2.5.0 — iOS Sounds & Boot Animation
ui_print() { printf '%s\n' "$1"; }
[ -n "${MODPATH:-}" ] || { echo "MODPATH is not set - run from KernelSU"; exit 1; }
MODULES_DIR=${SMOOTHROM_MODULES_DIR:-/data/adb/modules}
STATE_DIR=${SROM_STATE_DIR:-/data/adb/smoothrom}
API=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)
case "$API" in ''|*[!0-9]*) API=0 ;; esac
[ "$API" -lt 34 ] && { ui_print "! Android 14+ (SDK 34) required"; exit 1; }
ui_print "- SmoothROM v2.5.0 iOS Sounds & Boot Animation"
chmod 0755 "$MODPATH/service.sh" "$MODPATH/uninstall.sh" "$MODPATH/customize.sh" 2>/dev/null || true
[ -f "$MODPATH/system/bin/srom_lib.sh" ] && chmod 0755 "$MODPATH/system/bin/srom_lib.sh"
ui_print "- Sounds are copied to Ringtones/Notifications/Alarms after reboot"
ui_print "- Boot animation applies only if KernelSU overlayfs is active"
# Remove superseded visual modules (their overlays target the same resources).
for legacy in smoothrom_v230_systemui smoothrom_v231_systemui \
              smoothrom-glass-bundle ios-glass-overlay systemui-liquid-glass; do
  if [ -d "$MODULES_DIR/$legacy" ]; then
    touch "$MODULES_DIR/$legacy/remove"
    ui_print "- Scheduled removal of superseded module: $legacy"
  fi
done

# v2.5.0 design-system preset (edit to switch between the seven palettes).
# ios | crystal | frosted | neon | aqua | minimal | aurora
if [ ! -f "$STATE_DIR/style.conf" ]; then
  printf 'STYLE=ios\n' > "$STATE_DIR/style.conf" 2>/dev/null || true
fi
_style=$(sed -n 's/^STYLE=//p' "$STATE_DIR/style.conf" 2>/dev/null | head -n 1)
ui_print "- Palette preset: ${_style:-ios} (edit $STATE_DIR/style.conf, then re-run)"

ui_print "- Installation complete. Reboot to apply."
