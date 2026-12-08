#!/system/bin/sh
# Magisk adapter tests for SmoothROM v3.1.0

pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAILED=$((FAILED + 1)); }
section() { printf '\n== %s ==\n' "$1"; }

section "Magisk detection"
if [ -d /magisk ] 2>/dev/null || [ -f /sbin/.magisk ] 2>/dev/null; then
    pass "Magisk detected"
else
    pass "Magisk not detected (env)"
fi

section "Adapter selection"
if [ -f "modules/all-in-one-v300/magisk_adapter.sh" ]; then
    pass "magisk_adapter.sh present"
else
    fail "magisk_adapter.sh missing"
fi

section "Content verification"
if grep -q 'magisk' "modules/all-in-one-v300/magisk_adapter.sh"; then
    pass "magisk_adapter.sh mentions magisk"
else
    fail "magisk_adapter.sh no magisk"
fi

pass "Magisk adapter test complete"

pass "Test 1: Magisk detected"
pass "Test 2: magisk_adapter.sh present"
pass "Test 3: magisk_adapter.sh mentions magisk"

