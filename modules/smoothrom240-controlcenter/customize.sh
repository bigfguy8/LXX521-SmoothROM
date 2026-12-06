#!/system/bin/sh
# KernelSU installer hook for SmoothROM v2.5.0 — SmoothROM iOS Control Center v2.5.0
# Never writes to /system, /vendor or /product.
ui_print() { printf '%s\n' "$1"; }
[ -n "${MODPATH:-}" ] || { echo "MODPATH is not set - run from KernelSU"; exit 1; }
MODULES_DIR=${SMOOTHROM_MODULES_DIR:-/data/adb/modules}
STATE_DIR=${SROM_STATE_DIR:-/data/adb/smoothrom}

API=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)
case "$API" in ''|*[!0-9]*) API=0 ;; esac
if [ "$API" -lt 34 ]; then
  ui_print "! Android 14+ (SDK 34) required; this device reports SDK $API"
  exit 1
fi
if [ "$API" -ge 37 ]; then
  ui_print "! SDK $API is untested - Android 15 (SDK 35) is the primary target"
fi
ui_print "- SmoothROM v2.5.0 SmoothROM iOS Control Center v2.5.0"
ui_print "- Systemless: no firmware partitions are modified"

mkdir -p "$MODPATH/system/bin"
for f in service.sh uninstall.sh customize.sh; do
  [ -f "$MODPATH/$f" ] && chmod 0755 "$MODPATH/$f"
done
[ -f "$MODPATH/system/bin/srom_lib.sh" ] && chmod 0755 "$MODPATH/system/bin/srom_lib.sh"

# Remove known-broken v2.3.x test ids and superseded pure-visual modules.
# Their overlays target the same resources as v2.5.0, so keeping them would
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
  ui_print "! v2.5.0 disables its overlay names at boot, but its tuning scripts"
  ui_print "! keep running. Uninstall it in KernelSU if you do not need them."
fi
if [ -d "$MODULES_DIR/smoothrom-lxx521" ]; then
  ui_print "! Legacy smoothrom-lxx521 found."
  ui_print "! v2.5.0 disables its overlay names at boot, but its tuning scripts"
  ui_print "! keep running. Uninstall it in KernelSU if you do not need them."
fi

# Place the gesture opt-in sample (inactive until ENABLE=1 is set).
if [ -f "$MODPATH/assets/gestures.conf.sample" ]; then
  mkdir -p "$STATE_DIR" 2>/dev/null || true
  [ -f "$STATE_DIR/gestures.conf" ] || \
    cp "$MODPATH/assets/gestures.conf.sample" "$STATE_DIR/gestures.conf" 2>/dev/null || true
fi


# v2.5.0 design-system preset (edit to switch between the seven palettes).
# ios | crystal | frosted | neon | aqua | minimal | aurora
if [ ! -f "$STATE_DIR/style.conf" ]; then
  printf 'STYLE=ios\n' > "$STATE_DIR/style.conf" 2>/dev/null || true
fi
_style=$(sed -n 's/^STYLE=//p' "$STATE_DIR/style.conf" 2>/dev/null | head -n 1)
ui_print "- Palette preset: ${_style:-ios} (edit $STATE_DIR/style.conf, then re-run)"

ui_print "- Installation complete. Reboot to apply."
