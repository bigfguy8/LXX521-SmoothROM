#!/bin/sh
# SmoothROM Magisk detection and adapter tests (fixture-only).
# Extracts the real detection function from customize.sh instead of mirroring it.
set -u
ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT" || exit 1

FAILED=0
pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAILED=$((FAILED + 1)); }
section() { printf '\n== %s ==\n' "$1"; }

TMP=$(mktemp -d "${TMPDIR:-/tmp}/srom-magisk.XXXXXX") || exit 1
trap 'rm -rf "$TMP"' EXIT INT TERM
MODULE_DIR="modules/all-in-one-v300"

section "Magisk detection (real function)"
awk '/^srom_detect_root_platform\(\) \{/{f=1} f{print} f&&/^\}/{exit}' \
    "$MODULE_DIR/customize.sh" > "$TMP/detect.sh"
if grep -q 'magisk' "$TMP/detect.sh"; then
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
    _got=$(run_detect "$1" "${2:-}")
    if [ "$_got" = "$3" ]; then
        pass "detect[$1] = $3"
    else
        fail "detect[$1]: want $3 got $_got"
    fi
}

mkcase magisk-bin
touch "$TMP/cases/magisk-bin/adb/magisk/magisk"
chmod +x "$TMP/cases/magisk-bin/adb/magisk/magisk"
expect_detect magisk-bin "" magisk

mkcase magisk-env
expect_detect magisk-env "$TMP/cases/magisk-env/fake-magisktmp" magisk

mkcase stale-magisk-on-ksu
touch "$TMP/cases/stale-magisk-on-ksu/adb/ksud" \
      "$TMP/cases/stale-magisk-on-ksu/adb/magisk/magisk"
chmod +x "$TMP/cases/stale-magisk-on-ksu/adb/ksud" \
         "$TMP/cases/stale-magisk-on-ksu/adb/magisk/magisk"
expect_detect stale-magisk-on-ksu "" kernelsu

mkcase none
expect_detect none "" none

if grep -Fq -- '-d "/sbin/.magisk"' "$MODULE_DIR/customize.sh"; then
    pass "detection recognizes /sbin/.magisk directories (not only files)"
else
    fail "detection still probes /sbin/.magisk as a file only"
fi
if grep -Fq -- '-d "/sbin/.magisk"' "$MODULE_DIR/magisk_adapter.sh"; then
    pass "adapter recognizes /sbin/.magisk directories (not only files)"
else
    fail "adapter still probes /sbin/.magisk as a file only"
fi

section "Magisk adapter sourcing"
FX="$TMP/fx"
mkdir -p "$FX/mod" "$FX/adb/magisk" "$FX/state"
for _f in module.prop service.sh uninstall.sh customize.sh; do
    printf '# fixture\n' > "$FX/mod/$_f"
done
printf 'sentinel-do-not-touch\n' > "$TMP/sentinel.txt"

source_adapter() {
    _modpath=$1
    _magtmp=${2:-}
    (
        MODPATH="$_modpath"
        SROM_ADB_DIR="$FX/adb"
        STATE_DIR="$FX/state"
        SROM_STATE_DIR="$FX/state"
        MAGISKTMP="$_magtmp"
        export MODPATH SROM_ADB_DIR STATE_DIR SROM_STATE_DIR MAGISKTMP
        ui_print() { printf '%s\n' "$1"; }
        . "$MODULE_DIR/magisk_adapter.sh"
    )
}

touch "$FX/adb/magisk/magisk"; chmod +x "$FX/adb/magisk/magisk"
_out=$(source_adapter "$FX/mod" 2>&1); _rc=$?
if [ "$_rc" -eq 0 ] \
        && printf '%s' "$_out" | grep -q 'Magisk adapter: verifying' \
        && printf '%s' "$_out" | grep -q 'Magisk adapter: interface verification complete' \
        && printf '%s' "$_out" | grep -q 'Magisk: module.prop present' \
        && printf '%s' "$_out" | grep -q 'Magisk: service.sh present' \
        && printf '%s' "$_out" | grep -q 'Magisk: uninstall.sh present'; then
    pass "adapter verifies module interface when Magisk binary is present"
else
    fail "adapter with Magisk present: rc=$_rc out=$_out"
fi

rm -f "$FX/adb/magisk/magisk"
_out=$(source_adapter "$FX/mod" "$FX/fake-magisktmp" 2>&1); _rc=$?
if [ "$_rc" -eq 0 ] && printf '%s' "$_out" | grep -q 'Magisk adapter: verifying'; then
    pass "adapter selects Magisk path when MAGISKTMP is set"
else
    fail "adapter with MAGISKTMP present: rc=$_rc out=$_out"
fi

_before=$(find "$TMP" -maxdepth 2 | sort)
_out=$(source_adapter "$FX/mod" "" 2>&1); _rc=$?
_after=$(find "$TMP" -maxdepth 2 | sort)
if [ "$_rc" -eq 0 ] && printf '%s' "$_out" | grep -q 'Magisk not detected'; then
    pass "adapter falls back gracefully when Magisk is absent (exit 0)"
else
    fail "adapter missing-Magisk fallback: rc=$_rc out=$_out"
fi
if printf '%s' "$_out" | grep -q 'interface verification complete'; then
    fail "adapter claims verification complete on missing-Magisk fallback"
else
    pass "fallback does not claim interface verification complete"
fi
if [ "$_before" = "$_after" ] && [ "$(cat "$TMP/sentinel.txt")" = "sentinel-do-not-touch" ]; then
    pass "fallback creates nothing outside fixture state dirs"
else
    fail "fallback had filesystem side effects outside fixture state dirs"
fi

touch "$FX/adb/magisk/magisk"; chmod +x "$FX/adb/magisk/magisk"
_out=$(source_adapter "" "" 2>&1); _rc=$?
if [ "$_rc" -eq 0 ] && printf '%s' "$_out" | grep -q 'module.prop missing'; then
    pass "adapter handles empty MODPATH gracefully (exit 0)"
else
    fail "adapter empty-MODPATH handling: rc=$_rc out=$_out"
fi

if grep -Eq '^[[:space:]]*rm[[:space:]]' "$MODULE_DIR/magisk_adapter.sh"; then
    fail "magisk_adapter.sh contains an rm command"
else
    pass "magisk_adapter.sh contains no rm commands"
fi
if grep -Eq 'mkdir[[:space:]]+(-p[[:space:]]+)?/magisk([[:space:]]|$)' \
        "$MODULE_DIR/magisk_adapter.sh" "$MODULE_DIR/customize.sh"; then
    fail "script contains 'mkdir /magisk'"
else
    pass "no script creates /magisk"
fi

printf '\n'
if [ "$FAILED" -eq 0 ]; then
    echo "All Magisk adapter tests passed."
    exit 0
fi
echo "$FAILED Magisk adapter test(s) failed."
exit 1
