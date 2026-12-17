#!/bin/sh
# SmoothROM KernelSU Next detection and adapter tests (fixture-only).
# Extracts the real detection function from customize.sh instead of mirroring it.
set -u
ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT" || exit 1

FAILED=0
pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAILED=$((FAILED + 1)); }
section() { printf '\n== %s ==\n' "$1"; }

TMP=$(mktemp -d "${TMPDIR:-/tmp}/srom-ksu.XXXXXX") || exit 1
trap 'rm -rf "$TMP"' EXIT INT TERM
MODULE_DIR="modules/all-in-one-v300"

section "KernelSU detection (real function)"
awk '/^srom_detect_root_platform\(\) \{/{f=1} f{print} f&&/^\}/{exit}' \
    "$MODULE_DIR/customize.sh" > "$TMP/detect.sh"
if grep -q 'kernelsu_next' "$TMP/detect.sh"; then
    pass "extracted srom_detect_root_platform from customize.sh"
else
    fail "could not extract detection function"
fi

mkcase() {
    mkdir -p "$TMP/cases/$1/adb/modules/smoothrom300-allinone" \
             "$TMP/cases/$1/adb/ksu/log" "$TMP/cases/$1/adb/magisk"
}
run_detect() {
    _case=$1
    _magtmp=${2:-}
    (
        MODPATH="$TMP/cases/$_case/adb/modules/smoothrom300-allinone"
        SROM_ADB_DIR="$TMP/cases/$_case/adb"
        MAGISKTMP="$_magtmp"
        export MODPATH SROM_ADB_DIR MAGISKTMP
        ui_print() { :; }
        srom_log() { :; }
        . "$TMP/detect.sh"
        srom_detect_root_platform >/dev/null 2>&1
        printf '%s' "$SROM_ROOT_PLATFORM"
    )
}
expect_detect() {
    _got=$(run_detect "$1" "${3:-}")
    if [ "$_got" = "$2" ]; then
        pass "detect[$1] = $2"
    else
        fail "detect[$1]: want $2 got $_got"
    fi
}

mkcase next
touch "$TMP/cases/next/adb/ksud" "$TMP/cases/next/adb/ksu/log/logcat.log"
chmod +x "$TMP/cases/next/adb/ksud"
expect_detect next kernelsu_next

mkcase standard
touch "$TMP/cases/standard/adb/ksud"
chmod +x "$TMP/cases/standard/adb/ksud"
expect_detect standard kernelsu

mkcase legacy-ksu
touch "$TMP/cases/legacy-ksu/adb/ksu/ksu"
chmod +x "$TMP/cases/legacy-ksu/adb/ksu/ksu"
expect_detect legacy-ksu kernelsu

mkcase next-priority
touch "$TMP/cases/next-priority/adb/ksud" \
      "$TMP/cases/next-priority/adb/ksu/log/logcat.log" \
      "$TMP/cases/next-priority/adb/magisk/magisk"
chmod +x "$TMP/cases/next-priority/adb/ksud" "$TMP/cases/next-priority/adb/magisk/magisk"
expect_detect next-priority kernelsu_next

mkcase magisk-env
expect_detect magisk-env magisk "fixture-magisktmp"

mkcase none
expect_detect none none

section "KernelSU Next adapter sourcing"
FX="$TMP/fx"
mkdir -p "$FX/mod" "$FX/adb" "$FX/state" "$FX/lock" "$FX/cache"
for _f in module.prop service.sh uninstall.sh customize.sh; do
    printf '# fixture\n' > "$FX/mod/$_f"
done

source_adapter() {
    _modpath=$1
    (
        MODPATH="$_modpath"
        SROM_ADB_DIR="$FX/adb"
        STATE_DIR="$FX/state"
        SROM_STATE_DIR="$FX/state"
        SROM_LOCK_DIR="$FX/lock"
        SROM_RESOURCE_CACHE="$FX/cache"
        export MODPATH SROM_ADB_DIR STATE_DIR SROM_STATE_DIR SROM_LOCK_DIR SROM_RESOURCE_CACHE
        ui_print() { printf '%s\n' "$1"; }
        . "$MODULE_DIR/ksu_adapter.sh"
    )
}

touch "$FX/adb/ksud"; chmod +x "$FX/adb/ksud"
_out=$(source_adapter "$FX/mod" 2>&1); _rc=$?
if [ "$_rc" -eq 0 ] \
        && printf '%s' "$_out" | grep -q 'KernelSU Next adapter: verifying' \
        && printf '%s' "$_out" | grep -q 'KernelSU Next adapter: interface verification complete'; then
    pass "adapter verifies interface when ksud is present (exit 0)"
else
    fail "adapter with ksud present: rc=$_rc out=$_out"
fi
if printf '%s' "$_out" | grep -q 'KernelSU Next: module.prop present' \
        && printf '%s' "$_out" | grep -q 'KernelSU Next: service.sh present' \
        && printf '%s' "$_out" | grep -q 'KernelSU Next: uninstall.sh present'; then
    pass "adapter checks module.prop, service.sh, and uninstall.sh"
else
    fail "adapter did not report all required module files"
fi
if [ -d "$FX/lock" ] && [ -d "$FX/cache" ]; then
    pass "adapter creates fixture lock and resource-cache dirs"
else
    fail "adapter did not create fixture state dirs"
fi

rm -f "$FX/adb/ksud"
_out=$(source_adapter "$FX/mod" 2>&1); _rc=$?
if [ "$_rc" -eq 0 ] && printf '%s' "$_out" | grep -q 'KSud not found'; then
    pass "adapter falls back gracefully when ksud is missing (exit 0)"
else
    fail "adapter missing-ksud fallback: rc=$_rc out=$_out"
fi
if printf '%s' "$_out" | grep -q 'interface verification complete'; then
    fail "adapter claims verification complete on missing-ksud fallback"
else
    pass "fallback does not claim interface verification complete"
fi

touch "$FX/adb/ksud"; chmod +x "$FX/adb/ksud"
_out=$(source_adapter "" 2>&1); _rc=$?
if [ "$_rc" -eq 0 ] && printf '%s' "$_out" | grep -q 'module.prop missing'; then
    pass "adapter handles empty MODPATH gracefully (exit 0)"
else
    fail "adapter empty-MODPATH handling: rc=$_rc out=$_out"
fi

if grep -Eq '^[[:space:]]*rm[[:space:]]' "$MODULE_DIR/ksu_adapter.sh"; then
    fail "ksu_adapter.sh contains an rm command"
else
    pass "ksu_adapter.sh contains no rm commands"
fi
if grep -Eq 'mkdir[[:space:]]+(-p[[:space:]]+)?/magisk([[:space:]]|$)' \
        "$MODULE_DIR/ksu_adapter.sh" "$MODULE_DIR/customize.sh"; then
    fail "script contains 'mkdir /magisk'"
else
    pass "no script creates /magisk"
fi

printf '\n'
if [ "$FAILED" -eq 0 ]; then
    echo "All KernelSU adapter tests passed."
    exit 0
fi
echo "$FAILED KernelSU adapter test(s) failed."
exit 1
