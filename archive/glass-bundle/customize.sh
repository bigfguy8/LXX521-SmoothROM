#!/system/bin/sh
# shellcheck shell=sh
# Install-time cleanup: remove the two legacy glass modules so the merged
# bundle is the single source of truth with no duplicate overlays.
ui_print() { echo "$*"; }
ui_print "SmoothROM Liquid Glass Bundle: removing legacy glass modules..."
rm -rf /data/adb/modules/ios-glass-overlay /data/adb/modules/systemui-liquid-glass
ui_print "Legacy modules removed. Bundle owns all 13 overlays."
exit 0
