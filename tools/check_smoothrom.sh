#!/system/bin/sh
# SmoothROM v3.1.0 on-device health check for LXX521 (KernelSU-Next)
# Run in Termux:  sh tools/check_smoothrom.sh
# All privileged checks run via su -c (unrooted Android hides processes/overlay service).

echo "=== 0. Android Version ==="
echo "SDK=$(getprop ro.build.version.sdk 2>/dev/null) Release=$(getprop ro.build.version.release 2>/dev/null)"

echo ""
echo "=== 1. KernelSU / KernelSU-Next Module Check ==="
su -c "ksud module list 2>/dev/null | grep -i smoothrom" || echo "No smoothrom module in ksud list"

echo ""
echo "=== 2. SmoothROM Overlays Check (srom300_*) ==="
su -c 'cmd overlay list 2>/dev/null | grep -i "com.android.shell:srom300_"' || echo "No srom300_ overlays found (overlay service may be unavailable on SDK 36+)"

echo ""
echo "=== 3. SmoothROM Processes Check ==="
su -c "ps -A -o pid,ppid,args 2>/dev/null | grep -E 'srom300|smoothrom300' | grep -v grep" || echo "No smoothrom processes running"
echo "(service.sh exits after applying overlays - its absence is normal)"

echo ""
echo "=== 4. Lock Files + Live PIDs ==="
su -c 'for f in /data/local/tmp/srom300_*.pid; do [ -f "$f" ] || continue; p=$(cat "$f" 2>/dev/null); if [ -d "/proc/$p" ]; then echo "OK   $f -> pid $p"; else echo "STALE $f -> pid $p"; fi; done' || echo "No lock files found"

echo ""
echo "=== 5. SmoothROM Service Log Tail ==="
su -c "tail -n 15 /cache/smoothrom_v300_allinone.log 2>/dev/null" || echo "Log file not found or unreadable"

echo ""
echo "=== 6. Telephony Check ==="
su -c "pm list packages -e 2>/dev/null | grep -E 'mediatek.telephony|mediatek.ims|mms.service'" || echo "Telephony packages not enabled"
