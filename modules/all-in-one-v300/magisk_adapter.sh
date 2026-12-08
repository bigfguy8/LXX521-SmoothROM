#!/system/bin/sh
# Magisk adapter for SmoothROM v3.1.0
# Verifies /magisk presence and ensures module interface

if [ ! -d /magisk ] && [ ! -f /sbin/.magisk ]; then
    echo "Magisk not found - falling back to systemless behavior"
    exit 0
fi

mkdir -p /magisk/modules/smoothrom

echo "Magisk adapter active - /magisk presence verified"

exit 0
