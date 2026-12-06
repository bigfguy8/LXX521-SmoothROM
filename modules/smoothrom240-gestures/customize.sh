#!/system/bin/sh
# KernelSU installer hook for SmoothROM v2.4.1 — iOS Gestures (opt-in)
ui_print() { printf '%s\n' "$1"; }
[ -n "${MODPATH:-}" ] || { echo "MODPATH is not set - run from KernelSU"; exit 1; }
MODULES_DIR=${SMOOTHROM_MODULES_DIR:-/data/adb/modules}
STATE_DIR=${SROM_STATE_DIR:-/data/adb/smoothrom}
API=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)
case "$API" in ''|*[!0-9]*) API=0 ;; esac
[ "$API" -lt 34 ] && { ui_print "! Android 14+ (SDK 34) required"; exit 1; }
ui_print "- SmoothROM v2.4.1 iOS Gestures (INACTIVE by default)"
chmod 0755 "$MODPATH/service.sh" "$MODPATH/uninstall.sh" "$MODPATH/customize.sh" 2>/dev/null || true
[ -f "$MODPATH/system/bin/srom_lib.sh" ] && chmod 0755 "$MODPATH/system/bin/srom_lib.sh"
# Remove known-broken v2.3.x test ids and superseded pure-visual modules.
# Their overlays target the same resources as v2.4.1, so keeping them would
# make the effective colour order-dependent.
for legacy in smoothrom_v230_systemui smoothrom_v231_systemui \
              smoothrom-glass-bundle ios-glass-overlay systemui-liquid-glass; do
  if [ -d "$MODULES_DIR/$legacy" ]; then
    touch "$MODULES_DIR/$legacy/remove"
    ui_print "- Scheduled removal of superseded module: $legacy"
  fi
done
if [ -d "$MODULES_DIR/smoothrom-lxx521" ]; then
  ui_print "! Legacy smoothrom-lxx521 found."
  ui_print "! v2.4.1 disables its overlay names at boot, but its tuning scripts"
  ui_print "! keep running. Uninstall it in KernelSU if you do not need them."
fi

mkdir -p "$STATE_DIR" 2>/dev/null || true
if [ ! -f "$STATE_DIR"/gestures.conf ] && [ -f "$MODPATH/assets/gestures.conf.sample" ]; then
  cp "$MODPATH/assets/gestures.conf.sample" "$STATE_DIR/gestures.conf" 2>/dev/null || true
fi
ui_print "- Config: $STATE_DIR/gestures.conf (ENABLE=0)"
ui_print "- Set ENABLE=1 and reboot to apply. Uninstall restores originals."
ui_print "- Installation complete."
