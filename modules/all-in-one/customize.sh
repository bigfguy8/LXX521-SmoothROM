#!/system/bin/sh
# shellcheck shell=sh
# Install-time cleanup: remove the two legacy glass modules so the merged
# ALL-IN-ONE module is the single source of truth with no duplicate overlays.
ui_print() { echo "$*"; }
ui_print "SmoothROM ALL-IN-ONE: removing legacy glass modules..."
rm -rf /data/adb/modules/ios-glass-overlay /data/adb/modules/systemui-liquid-glass /data/adb/modules/glass-bundle
ui_print "Legacy modules removed. ALL-IN-ONE module owns all overlays."
exit 0