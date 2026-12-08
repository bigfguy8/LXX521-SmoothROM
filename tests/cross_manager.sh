#!/bin/sh
# SmoothROM Phase 9 cross-root-manager offline validation.
# Extracts the real srom_detect_root_platform() from customize.sh and
# exercises it, both adapters, and the shared upgrade logic against
# mktemp fixtures only. Never touches real system paths (/data/adb,
# /magisk, ...) and never requires a device or root manager.
# Classification: SIMULATED / CODE-VERIFIED only. NOT device-verified.
set -u
ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT" || exit 1

FAILED=0
pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAILED=$((FAILED + 1)); }
section() { printf '\n== %s ==\n' "$1"; }

TMP=$(mktemp -d "${TMPDIR:-/tmp}/srom-xmgr.XXXXXX") || exit 1
trap 'rm -rf "$TMP"' EXIT INT TERM

MODULE_DIR="modules/all-in-one-v300"

# --------------------------------------------------------------------------
section "Detection function extraction (real code under test)"
# --------------------------------------------------------------------------
awk '/^srom_detect_root_platform\(\) \{/{f=1} f{print} f&&/^\}/{exit}' \
    "$MODULE_DIR/customize.sh" > "$TMP/detect.sh"
if grep -q 'kernelsu_next' "$TMP/detect.sh" && grep -q 'magisk' "$TMP/detect.sh"; then
    pass "extracted srom_detect_root_platform from customize.sh"
else
    fail "could not extract detection function from customize.sh"
fi
# Phase 8 regression: the hardware-verified log string must survive.
if grep -q 'detected KernelSU Next platform' "$MODULE_DIR/customize.sh"; then
    pass "Phase 8 detection log string preserved"
else
    fail "Phase 8 detection log string missing from customize.sh"
fi

# --------------------------------------------------------------------------
section "Detection matrix (fixtures only)"
# --------------------------------------------------------------------------
mkcase() {
    mkdir -p "$TMP/cases/$1/adb/modules/smoothrom300-allinone" \
             "$TMP/cases/$1/adb/ksu/log" "$TMP/cases/$1/adb/magisk"
}
run_detect() {
    _case="$1"
    _magtmp="${2:-}"
    _adbdir="${3:-$TMP/cases/$_case/adb}"
    (
        MODPATH="$TMP/cases/$_case/adb/modules/smoothrom300-allinone"
        SROM_ADB_DIR="$_adbdir"
        MAGISKTMP="$_magtmp"
        export MODPATH SROM_ADB_DIR MAGISKTMP
        ui_print() { :; }
        srom_log() { :; }
        . "$TMP/detect.sh"
        srom_detect_root_platform >/dev/null 2>&1
        printf '%s' "$SROM_ROOT_PLATFORM"
    )
}
expect_platform() {
    _name="$1"; _want="$2"; _magtmp="${3:-}"; _adbdir="${4:-}"
    if [ -n "$_adbdir" ]; then
        _got=$(run_detect "$_name" "$_magtmp" "$_adbdir")
    else
        _got=$(run_detect "$_name" "$_magtmp")
    fi
    if [ "$_got" = "$_want" ]; then
        pass "detect[$_name] = $_want"
    else
        fail "detect[$_name]: want $_want got $_got"
    fi
}

mkcase next
touch "$TMP/cases/next/adb/ksud" "$TMP/cases/next/adb/ksu/log/logcat.log"
chmod +x "$TMP/cases/next/adb/ksud"
expect_platform next kernelsu_next

mkcase next-stale-magisk
touch "$TMP/cases/next-stale-magisk/adb/ksud" \
      "$TMP/cases/next-stale-magisk/adb/ksu/log/logcat.log" \
      "$TMP/cases/next-stale-magisk/adb/magisk/magisk"
chmod +x "$TMP/cases/next-stale-magisk/adb/ksud" "$TMP/cases/next-stale-magisk/adb/magisk/magisk"
expect_platform next-stale-magisk kernelsu_next

mkcase standard-ksud
touch "$TMP/cases/standard-ksud/adb/ksud"
chmod +x "$TMP/cases/standard-ksud/adb/ksud"
expect_platform standard-ksud kernelsu

mkcase standard-ksud-magisk
touch "$TMP/cases/standard-ksud-magisk/adb/ksud" \
      "$TMP/cases/standard-ksud-magisk/adb/magisk/magisk"
chmod +x "$TMP/cases/standard-ksud-magisk/adb/ksud" "$TMP/cases/standard-ksud-magisk/adb/magisk/magisk"
expect_platform standard-ksud-magisk kernelsu

mkcase standard-ksufile
touch "$TMP/cases/standard-ksufile/adb/ksu/ksu"
chmod +x "$TMP/cases/standard-ksufile/adb/ksu/ksu"
expect_platform standard-ksufile kernelsu

mkcase magisk-bin
touch "$TMP/cases/magisk-bin/adb/magisk/magisk"
chmod +x "$TMP/cases/magisk-bin/adb/magisk/magisk"
expect_platform magisk-bin magisk

mkcase magisk-env
expect_platform magisk-env magisk "$TMP/cases/magisk-env/fake-magistmp"

mkcase none
expect_platform none none

mkcase relative-only
touch "$TMP/cases/relative-only/adb/ksud"
chmod +x "$TMP/cases/relative-only/adb/ksud"
expect_platform relative-only kernelsu "" "$TMP/cases/relative-only/nowhere"

# --------------------------------------------------------------------------
section "Adapter sourcing in fixture environments"
# --------------------------------------------------------------------------
FX="$TMP/fx"
mkdir -p "$FX/mod" "$FX/adb"
for _f in module.prop service.sh uninstall.sh customize.sh; do
    printf '# fixture\n' > "$FX/mod/$_f"
done
printf 'sentinel-do-not-touch\n' > "$TMP/sentinel.txt"

source_adapter() {
    _adapter="$1"; _modpath="$2"
    (
        MODPATH="$_modpath"
        SROM_ADB_DIR="$FX/adb"
        STATE_DIR="$FX/state"
        SROM_STATE_DIR="$FX/state"
        SROM_LOCK_DIR="$FX/lock"
        SROM_RESOURCE_CACHE="$FX/cache"
        export MODPATH SROM_ADB_DIR STATE_DIR SROM_STATE_DIR SROM_LOCK_DIR SROM_RESOURCE_CACHE
        ui_print() { printf '%s\n' "$1"; }
        case "$_adapter" in
            ksu_adapter.sh) . "$MODULE_DIR/ksu_adapter.sh" ;;
            magisk_adapter.sh) . "$MODULE_DIR/magisk_adapter.sh" ;;
        esac
    )
}

# KernelSU Next present.
touch "$FX/adb/ksud"; chmod +x "$FX/adb/ksud"
_out=$(source_adapter ksu_adapter.sh "$FX/mod" 2>&1); _rc=$?
if [ "$_rc" -eq 0 ] && printf '%s' "$_out" | grep -q 'KernelSU Next adapter: verifying'; then
    pass "ksu_adapter runs with ksud present (exit 0)"
else
    fail "ksu_adapter with ksud present: rc=$_rc out=$_out"
fi

# KernelSU Next missing executable: graceful fallback, exit 0.
rm -f "$FX/adb/ksud"
_out=$(source_adapter ksu_adapter.sh "$FX/mod" 2>&1); _rc=$?
if [ "$_rc" -eq 0 ] && printf '%s' "$_out" | grep -q 'KSud not found'; then
    pass "ksu_adapter falls back gracefully when ksud missing (exit 0)"
else
    fail "ksu_adapter missing-ksud fallback: rc=$_rc out=$_out"
fi

# Magisk present via adb/magisk/magisk.
mkdir -p "$FX/adb/magisk"
touch "$FX/adb/magisk/magisk"; chmod +x "$FX/adb/magisk/magisk"
_out=$(source_adapter magisk_adapter.sh "$FX/mod" 2>&1); _rc=$?
if [ "$_rc" -eq 0 ] && printf '%s' "$_out" | grep -q 'Magisk adapter: verifying'; then
    pass "magisk_adapter runs with magisk binary present (exit 0)"
else
    fail "magisk_adapter with magisk present: rc=$_rc out=$_out"
fi

# Magisk missing: graceful fallback, exit 0, and no /magisk-style
# directory is created inside or outside the fixture.
rm -rf "$FX/adb/magisk"
mkdir -p "$FX/state" "$FX/lock" "$FX/cache"
_before=$(find "$TMP" -maxdepth 2 | sort)
_out=$(source_adapter magisk_adapter.sh "$FX/mod" 2>&1); _rc=$?
_after=$(find "$TMP" -maxdepth 2 | sort)
if [ "$_rc" -eq 0 ] && printf '%s' "$_out" | grep -q 'Magisk not detected'; then
    pass "magisk_adapter falls back gracefully when magisk missing (exit 0)"
else
    fail "magisk_adapter missing-magisk fallback: rc=$_rc out=$_out"
fi
if [ "$_before" = "$_after" ] && [ "$(cat "$TMP/sentinel.txt")" = "sentinel-do-not-touch" ]; then
    pass "magisk_adapter fallback creates nothing outside its state dir (sentinel intact)"
else
    fail "magisk_adapter fallback had filesystem side effects outside fixture state"
fi

# Invalid environment: empty MODPATH still exits 0 with warnings
# (ksud present so the adapter enters its verification branch).
touch "$FX/adb/ksud"; chmod +x "$FX/adb/ksud"
_out=$(source_adapter ksu_adapter.sh "" 2>&1); _rc=$?
if [ "$_rc" -eq 0 ] && printf '%s' "$_out" | grep -q 'module.prop missing'; then
    pass "ksu_adapter handles empty MODPATH gracefully (exit 0)"
else
    fail "ksu_adapter empty-MODPATH handling: rc=$_rc out=$_out"
fi

# Static isolation: adapters must never create /magisk or delete files.
if grep -Eq 'mkdir[[:space:]]+(-p[[:space:]]+)?/magisk([[:space:]]|$)' \
        "$MODULE_DIR/magisk_adapter.sh" "$MODULE_DIR/ksu_adapter.sh" "$MODULE_DIR/customize.sh"; then
    fail "a script contains 'mkdir /magisk'"
else
    pass "no script creates /magisk"
fi
if grep -Eq '^[[:space:]]*rm[[:space:]]' "$MODULE_DIR/magisk_adapter.sh" "$MODULE_DIR/ksu_adapter.sh"; then
    fail "an adapter contains an rm command"
else
    pass "adapters contain no rm commands (cleanup stays in uninstall.sh)"
fi

# --------------------------------------------------------------------------
section "Shared upgrade logic round-trip (all platform labels)"
# --------------------------------------------------------------------------
UP="$TMP/up"
mkdir -p "$UP/state" "$UP/mod/overlay" "$UP/sd"
touch "$UP/mod/overlay/srom300_a" "$UP/mod/overlay/srom300_b"
printf 'navigation_mode=2\ntheme_customization_overlay_packages=com.example.theme\n' > "$UP/state/settings"

upgrade_roundtrip() {
    _platform="$1"
    (
        STATE_DIR="$UP/state"
        MODPATH="$UP/mod"
        MODDIR="$UP/mod"
        SROM_SDCARD="$UP/sd"
        SROM_ROOT_PLATFORM="$_platform"
        SROM_LOG_FILE="$UP/upgrade.log"
        export STATE_DIR MODPATH MODDIR SROM_SDCARD SROM_ROOT_PLATFORM SROM_LOG_FILE
        srom_setting_update() { printf 'setting %s\n' "$*" >> "$UP/calls.log"; }
        srom_enable_prefix() { printf 'enable %s\n' "$*" >> "$UP/calls.log"; }
        . "$MODULE_DIR/srom_upgrade.sh"
        srom_upgrade_save_state || exit 10
        grep -q '^NAV_BEFORE=2$' "$UP/state/upgrade_navigation.bak" || exit 11
        grep -q '^THEME_BEFORE=com.example.theme$' "$UP/state/upgrade_theme.bak" || exit 12
        grep -q '^DYN_BEFORE=2$' "$UP/state/upgrade_palette.bak" || exit 13
        printf 'navigation_mode=9\ntheme_customization_overlay_packages=\n' > "$UP/state/settings"
        srom_upgrade_restore_state || exit 14
        grep -q 'setting navigation_mode=2' "$UP/calls.log" || exit 15
        grep -q 'setting theme_customization_overlay_packages=com.example.theme' "$UP/calls.log" || exit 16
        [ ! -f "$UP/state/upgrade_navigation.bak" ] || exit 17
        # Platform check: match passes, mismatch fails.
        srom_upgrade_platform_check "$_platform" || exit 18
        if srom_upgrade_platform_check "other-platform" 2>/dev/null; then
            exit 19
        fi
        exit 0
    )
}
for _pfx in kernelsu_next kernelsu magisk none; do
    : > "$UP/calls.log"
    printf 'navigation_mode=2\ntheme_customization_overlay_packages=com.example.theme\n' > "$UP/state/settings"
    if upgrade_roundtrip "$_pfx"; then
        pass "srom_upgrade save/restore round-trip preserves settings [$_pfx]"
    else
        fail "srom_upgrade round-trip failed for platform $_pfx (see $UP/upgrade.log)"
    fi
done

# --------------------------------------------------------------------------
section "Summary"
# --------------------------------------------------------------------------
printf '\n'
if [ "$FAILED" -eq 0 ]; then
    echo "All cross-manager offline tests passed."
    echo "Classification: SIMULATED / CODE-VERIFIED. Physical-device verified: NOT PERFORMED."
    exit 0
fi
echo "$FAILED cross-manager test(s) failed."
exit 1
