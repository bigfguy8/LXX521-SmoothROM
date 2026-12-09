#!/system/bin/sh
# Read-only on-device inspection for SmoothROM v3.0.0.
# Run as root from Termux. Does not modify settings, modules, or files.
set +e

echo "== identity =="
id
getprop ro.product.model
getprop ro.build.version.release
getprop ro.build.version.sdk
getprop ro.build.fingerprint

echo "== modules =="
ls -la /data/adb/modules 2>&1

echo "== module.prop =="
for f in /data/adb/modules/*/module.prop; do
    [ -f "$f" ] || continue
    echo "--- $f"
    cat "$f"
done

echo "== module flags =="
for d in /data/adb/modules/*; do
    [ -d "$d" ] || continue
    [ -e "$d/disable" ] && echo "DISABLED $d"
    [ -e "$d/remove" ] && echo "REMOVE $d"
    [ -e "$d/update" ] && echo "UPDATE $d"
done

echo "== kernel su tooling =="
ls -l /data/adb/ksud /system/bin/ksud /data/adb/ksu 2>&1
ls -la /data/adb/ksu 2>&1

echo "== smoothrom state =="
ls -la /data/adb/smoothrom 2>&1
echo "-- backup --"
ls -la /data/adb/smoothrom/backup 2>&1
echo "-- disabled.conf --"
cat /data/adb/smoothrom/disabled.conf 2>&1
echo "-- gestures.conf --"
cat /data/adb/smoothrom/gestures.conf 2>&1

echo "== installed module tree =="
ls -la /data/adb/modules/smoothrom300-allinone 2>&1

echo "== display =="
wm size 2>&1
wm density 2>&1
dumpsys display 2>&1 | grep -E "mBaseDisplayInfo|DisplayDeviceInfo|density|real|override" | head -25

echo "== settings =="
settings get secure navigation_mode 2>&1
settings get secure theme_customization_overlay_packages 2>&1

echo "== overlay state =="
cmd overlay list 2>&1 | head -80

echo "== smoothrom log =="
tail -80 /cache/smoothrom_v300_allinone.log 2>&1

echo "== relevant logcat =="
logcat -d -t 5000 2>/dev/null | grep -iE "smoothrom|srom300|overlay|Resources|SystemUI|FATAL EXCEPTION|AndroidRuntime" | tail -100
