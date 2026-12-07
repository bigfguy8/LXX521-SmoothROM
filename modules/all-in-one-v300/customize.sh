#!/system/bin/sh
# KernelSU installer hook for SmoothROM v3.0.0 — ALL-IN-ONE
ui_print() { printf '%s\n' "$1"; }
[ -n "${MODPATH:-}" ] || { echo "MODPATH is not set - run from KernelSU"; exit 1; }
MODULES_DIR=${SMOOTHROM_MODULES_DIR:-/data/adb/modules}
STATE_DIR=${SROM_STATE_DIR:-/data/adb/smoothrom}
API=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)
case "$API" in ''|*[!0-9]*) API=0 ;; esac
if [ "$API" -lt 35 ]; then
  ui_print "! Android 15 (SDK 35) required; this device reports SDK $API"
  exit 1
fi
[ "$API" -ge 36 ] && ui_print "! SDK $API is best-effort and untested; Android 15 (SDK 35) is primary"
ui_print "- SmoothROM v3.0.0 ALL-IN-ONE (Fresh Start)"
ui_print "- Systemless: no firmware partitions are modified"
chmod 0755 "$MODPATH/service.sh" "$MODPATH/uninstall.sh" "$MODPATH/customize.sh" 2>/dev/null || true
chmod 0755 "$MODPATH/system/bin/srom_lib.sh" 2>/dev/null || true
chmod 0755 "$MODPATH/install-fonts.sh" 2>/dev/null || true

# Remove known-broken legacy modules
for legacy in smoothrom_v230_systemui smoothrom_v231_systemui \
              smoothrom-glass-bundle ios-glass-overlay systemui-liquid-glass \
              smoothrom240-allinone smoothrom240-systemui smoothrom240-lockscreen \
              smoothrom240-statusbar smoothrom240-controlcenter smoothrom240-battery \
              smoothrom240-visual smoothrom240-soundanim smoothrom240-gestures \
              smoothrom250-allinone smoothrom250-systemui smoothrom250-lockscreen \
              smoothrom250-statusbar smoothrom250-controlcenter smoothrom250-battery \
              smoothrom250-visual smoothrom250-soundanim smoothrom250-gestures \
              smoothrom280-allinone smoothrom290-allinone; do
  if [ -d "$MODULES_DIR/$legacy" ]; then
    touch "$MODULES_DIR/$legacy/remove"
    ui_print "- Scheduled removal of superseded module: $legacy"
  fi
done
if [ -d "$MODULES_DIR/smoothrom-lxx521" ]; then
  ui_print "! Legacy smoothrom-lxx521 found."
  ui_print "! v3.0.0 disables its overlay names at boot. Uninstall it if not needed."
fi

mkdir -p "$STATE_DIR" 2>/dev/null || true
if [ ! -f "$STATE_DIR"/gestures.conf ] && [ -f "$MODPATH/assets/gestures.conf.sample" ]; then
  cp "$MODPATH/assets/gestures.conf.sample" "$STATE_DIR/gestures.conf" 2>/dev/null || true
fi
ui_print "- Gestures are INACTIVE (enable in $STATE_DIR/gestures.conf)"

# v3.0.0 Fresh Start - one module, eight styles, runtime tints/dimensions only
ui_print "- Liquid Glass Pro: up to 108 tints/dimension overlays, 8 styles, 6 wallpapers, 5 tones, boot anim"
ui_print "- Installation complete. Reboot to apply."