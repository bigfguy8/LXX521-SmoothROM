#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# Debloat Script for LXX521 - Run in recovery or via Magisk

set -eu

# SDK detection (inherited from service.sh; re-detected on direct launch).
[ -f "${0%/*}/sdk_compat.sh" ] && . "${0%/*}/sdk_compat.sh"
smoothrom_detect_sdk 2>/dev/null || SMOOTHROM_SDK=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)

echo "=== Debloating LXX521 (SDK=$SMOOTHROM_SDK) ==="

# Intentionally NOT debloated: Gmail (com.google.android.gm), Google Pay
# (com.google.android.apps.nbu.paisa.user), Partner Setup and Setup Wizard —
# kept enabled so sign-in, payments and first-boot setup keep working.
# Also kept enabled by user request: Google Clock (com.google.android.deskclock),
# Google Photos (com.google.android.apps.photos), Calculator
# (com.google.android.calculator) and Calendar (com.google.android.calendar).
BLOAT_PACKAGES="
com.google.android.apps.magazines
com.google.android.music
com.google.android.videos
com.google.android.youtube
com.google.android.apps.maps
com.google.android.talk
com.google.android.apps.docs
com.google.android.apps.plus
com.google.android.keep
com.google.android.apps.wellbeing
com.google.android.apps.wallet
com.google.android.feedback
com.google.android.syncadapters.contacts
com.google.android.syncadapters.calendar
com.android.chrome
com.android.browser
com.android.email
com.android.mms
com.android.stk
com.android.captiveportallogin
com.lava.ota
com.lava.bugreport
com.lava.logtool
com.mtk.logger
com.mtk.mtlogger
com.mtk.thermallogger
com.mtk.batterywarning
com.mtk.camera.hdr
com.mtk.camera.panorama
com.mtk.camera.refocus
com.mtk.camera.beauty
com.mtk.camera.mav
com.mtk.camera.gcam
com.mtk.camera.portrait
com.mtk.camera.ai
com.mtk.camera.night
com.mtk.camera.pro
com.mtk.camera.slowmotion
com.mtk.camera.timelapse
com.mtk.camera.document
com.mtk.camera.qrcode
com.mtk.camera.ar
com.mtk.camera.vr
com.mtk.camera.3d
com.mtk.camera.arsticker
com.mtk.camera.facemask
com.mtk.camera.bodyreshape
com.mtk.camera.skinbeauty
com.mtk.camera.makeup
com.mtk.camera.hairstyle
com.mtk.camera.background
com.mtk.camera.watermark
com.mtk.camera.logo
com.mtk.camera.motion
com.mtk.camera.doodle
com.mtk.camera.collage
com.mtk.camera.gif
com.mtk.camera.scanner
com.mtk.camera.translate
com.mtk.camera.measure
com.mtk.camera.level
com.mtk.camera.compass
com.mtk.camera.flashlight
com.mtk.camera.mirror
com.mtk.camera.ruler
com.mtk.camera.magnifier
"

for pkg in $BLOAT_PACKAGES; do
  pm disable-user --user 0 "$pkg" 2>/dev/null || true
done

# Legacy keys below are Android 15 behavior; skip them on SDK 36+.
if [ "${SMOOTHROM_SDK36:-0}" != "1" ]; then
    settings put global device_config_ready 1
    settings put global send_action_app_error 0
    settings put global usage_stats_enabled 0
    settings put global backup_enabled 0
    settings put secure location_mode 0
fi

settings put global development_settings_enabled 1
settings put global adb_enabled 1
settings put global verifier_verify_adb_installs 0
settings put global package_verifier_enable 0
settings put global auto_time 1
settings put global auto_timezone 1
settings put global wifi_scan_always_enabled 0
settings put global bluetooth_scan_always_enabled 0
settings put global nearby_scanning_enabled 0
settings put global ble_scan_always_enabled 0
settings put secure wifi_scan_always_enabled 0
settings put secure bluetooth_scan_always_enabled 0
settings put secure location_history_enabled 0
cmd appops set com.google.android.gms RUN_IN_BACKGROUND ignore
cmd appops set com.google.android.gms RUN_ANY_IN_BACKGROUND ignore
cmd appops set com.google.android.googlequicksearchbox RUN_IN_BACKGROUND ignore

echo "=== Debloat Complete ==="
