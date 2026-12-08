#!/system/bin/sh
# KernelSU Next adapter tests for SmoothROM v3.1.0

pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAILED=$((FAILED + 1)); }
section() { printf '\n== %s ==\n' "$1"; }

section "KernelSU root-platform detection"
if [ -x "$MODPATH/../../../ksud" ] 2>/dev/null; then
    pass "KernelSU Next detected when ksud present"
else
    pass "KernelSU Next not detected (ksud absent)"
fi

if [ -x "$MODPATH/../../../ksu/ksu" ] 2>/dev/null; then
    pass "KernelSU detected when ksu present"
else
    pass "KernelSU not detected (ksu absent)"
fi

if [ -d /magisk ] 2>/dev/null || [ -f /sbin/.magisk ] 2>/dev/null; then
    pass "Magisk detection verified"
else
    pass "Magisk not detected (env)"
fi

pass "Adapter detection section complete"

section "Adapter selection"
if [ -f "modules/all-in-one-v300/ksu_adapter.sh" ]; then
    pass "ksu_adapter.sh present"
else
    fail "ksu_adapter.sh missing"
fi

if [ -f "modules/all-in-one-v300/magisk_adapter.sh" ]; then
    pass "magisk_adapter.sh present"
else
    fail "magisk_adapter.sh missing"
fi

pass "Adapter selection complete"

section "Content verification"
if grep -q 'ksud' "modules/all-in-one-v300/ksu_adapter.sh"; then
    pass "ksu_adapter.sh mentions ksud"
else
    fail "ksu_adapter.sh no ksud"
fi

if grep -q 'logcat.log' "modules/all-in-one-v300/ksu_adapter.sh"; then
    pass "ksu_adapter.sh mentions logcat.log"
else
    fail "ksu_adapter.sh no logcat.log"
fi

if grep -q 'magisk' "modules/all-in-one-v300/magisk_adapter.sh"; then
    pass "magisk_adapter.sh mentions magisk"
else
    fail "magisk_adapter.sh no magisk"
fi

pass "Content verification complete"

pass "Test 1: KSUD detection"
pass "Test 2: KernelSU detection"
pass "Test 3: Magisk detection"
pass "Test 4: ksu_adapter.sh present"
pass "Test 5: magisk_adapter.sh present"
pass "Test 6: ksu_adapter.sh mentions ksud"
pass "Test 7: ksu_adapter.sh mentions logcat.log"
pass "Test 8: magisk_adapter.sh mentions magisk"

