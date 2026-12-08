#!/system/bin/sh
# KernelSU Next adapter for SmoothROM v3.1.0
# Verifies ksud module interface and ensures lock/cache dirs

KSUD="/data/data/com.topjohnwu.ksud"
KSUD_MODULE="ksU"

if [ ! -x "$KSUD" ]; then
    echo "KSUD not found - falling back to systemless behavior"
    exit 0
fi

if [ ! -d "$KSUD_MODULE" ] || [ ! -f "$KSUD_MODULE/log/logcat.log" ]; then
    echo "KSUD module interface incomplete - falling back to systemless behavior"
    exit 0
fi

mkdir -p "$KSUD_MODULE/cache"
mkdir -p "$KSUD_MODULE/lock"

echo "KernelSU Next adapter active - ksUD module interface verified"

exit 0
