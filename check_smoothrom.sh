#!/data/data/com.termux/files/usr/bin/bash
# SmoothROM v2.1.1 on-device health check for LXX521 (KernelSU-Next)
# Run in Termux:  ./check_smoothrom.sh
# All privileged checks run via su -c (unrooted Android hides processes/overlay service).

echo "=== 0. Android Version ==="
echo "SDK=$(getprop ro.build.version.sdk 2>/dev/null) Release=$(getprop ro.build.version.release 2>/dev/null)"

echo ""
echo "=== 1. KernelSU / KernelSU-Next Module Check ==="
su -c "ksud module list 2>/dev/null | grep -i smoothrom" || echo "No smoothrom module in ksud list"

echo ""
echo "=== 2. iOS Glass Overlays Check (need 4 [x]) ==="
su -c 'cmd overlay list 2>/dev/null | grep -i ios_glass' || echo "No ios_glass overlays found (overlay service may be unavailable on SDK 36+)"

echo ""
echo "=== 3. SmoothROM Processes Check ==="
su -c "ps -A -o pid,ppid,args 2>/dev/null | grep 'smoothrom-lxx521' | grep -v grep" || echo "No smoothrom processes running"
echo "(service.sh exits after launching daemons - its absence is normal)"

echo ""
echo "=== 4. Lock Directories + Live PIDs ==="
su -c "for d in /data/local/tmp/smoothrom_*.lock; do [ -d \"\$d\" ] || continue; p=\$(cat \"\$d/pid\" 2>/dev/null); if [ -d \"/proc/\$p\" ]; then echo \"OK   \$d -> pid \$p\"; else echo \"STALE \$d -> pid \$p\"; fi; done" || echo "No lock directories found"

echo ""
echo "=== 5. display_freq_cap.log Tail ==="
su -c "tail -n 15 /cache/display_freq_cap.log 2>/dev/null" || echo "Log file not found or unreadable"

echo ""
echo "=== 6. Telephony Check ==="
su -c "pm list packages -e 2>/dev/null | grep -E 'mediatek.telephony|mediatek.ims|mms.service'" || echo "Telephony packages not enabled"
