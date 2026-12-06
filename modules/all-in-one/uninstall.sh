#!/system/bin/sh
# shellcheck shell=sh
# Disable/delete every fabricated overlay owned by the ALL-IN-ONE module.
# Merged from: SmoothROM main, iOS Glass Overlay, SystemUI Liquid Glass, Glass Bundle
for n in ios_glass_clock ios_glass_shade ios_glass_surface ios_glass_navbar \
         ios_glass_notification sysui_glass_speed sysui_glass_qs_btn sysui_glass_text \
         sysui_glass_qs_bg sysui_glass_qs_active sysui_glass_shade_bg sysui_glass_status_bg \
         ios_glass_surface2 ios_glass_accent ios_glass_accent2 ios_glass_accent3 ios_glass_accent4 ios_glass_bg; do
    cmd overlay disable "com.android.shell:$n" 2>/dev/null || true
    rm -f /data/resource-cache/com.android.shell-"$n"-* 2>/dev/null || true
    rm -f /data/resource-cache/data@resource-cache@com.android.shell-"$n"-* 2>/dev/null || true
done
rm -f /data/local/tmp/all_in_one_overlay.pid 2>/dev/null || true
exit 0