#!/bin/sh
# SmoothROM v3.0.0 end-to-end lifecycle test (host-side, mocked Android).
#
# Exercises the real release ZIP:
#   1. install      -> KernelSU customize.sh + module service.sh
#   2. upgrade      -> legacy v2.4.x/v2.5.x ids scheduled for removal
#   3. uninstall    -> overlays removed, gesture settings restored, media kept
#   4. rollback     -> reinstall the v3.0.0 ALL-IN-ONE and take over again
set -u
ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT" || exit 1
. "$ROOT/tests/mock_android.sh"

VERSION=$(cat VERSION)
AIO="LXX521_SmoothROM_v${VERSION}_ALL_IN_ONE_KSU.zip"
MODULE_ID=smoothrom300-allinone

TMP=$(mktemp -d "${TMPDIR:-/tmp}/srom-life.XXXXXX") || exit 1
trap 'rm -rf "$TMP"' EXIT

STATE="$TMP/state"
MODULES="$TMP/modules"
SDCARD="$TMP/sdcard"
LOGF="$TMP/service.log"
mkdir -p "$MODULES" "$SDCARD" "$STATE"

install_mocks "$TMP/bin" "$STATE"
seed_base_resources "$ROOT" "$STATE"
printf 'navigation_mode=1\ntheme_customization_overlay_packages=color_source=home_wallpaper\n' > "$STATE/settings"

export SMOOTHROM_MODULES_DIR="$MODULES"
export SROM_STATE_DIR="$STATE"
export SROM_SDCARD="$SDCARD"
export SROM_LOG_FILE="$LOGF"
export SROM_RESOURCE_CACHE="$TMP/resource-cache"
export SROM_LOCK_DIR="$TMP/run"
mkdir -p "$SROM_RESOURCE_CACHE" "$SROM_LOCK_DIR"

FAILED=0
pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAILED=$((FAILED + 1)); }
ovcount() { find "$STATE/ov" -maxdepth 1 -type f -name 'srom300_*' | wc -l | tr -d ' '; }
encount() { find "$STATE/enabled" -maxdepth 1 -type f -name 'srom300_*' | wc -l | tr -d ' '; }
TOTAL=$(awk '/^[[:space:]]*srom_(sysui|fw)(_int)?[[:space:]]/ {print $2}' "$ROOT/lib/srom_lib.sh" \
    | sort -u | wc -l | tr -d ' ')

if [ ! -f "$AIO" ]; then
    echo "missing $AIO - run 'make build'" >&2
    exit 1
fi

# ==========================================================================
echo "== 1. Install (ALL-IN-ONE) =="
for legacy in smoothrom240-allinone smoothrom250-allinone; do
    mkdir -p "$MODULES/$legacy"
    printf 'id=%s\n' "$legacy" > "$MODULES/$legacy/module.prop"
done
mkdir -p "$MODULES/unrelated-module"
printf 'id=unrelated-module\n' > "$MODULES/unrelated-module/module.prop"

mkdir -p "$TMP/aio"
unzip -q "$AIO" -d "$TMP/aio"
if MODPATH="$TMP/aio" sh "$TMP/aio/customize.sh" > "$TMP/install.out" 2>&1; then
    pass "customize.sh exited 0"
else
    fail "customize.sh failed: $(tail -n1 "$TMP/install.out")"
fi
grep -q "Scheduled removal of superseded module: smoothrom240-allinone" "$TMP/install.out" \
    && pass "legacy smoothrom240-allinone scheduled for removal" || fail "smoothrom240-allinone not scheduled"
grep -q "Scheduled removal of superseded module: smoothrom250-allinone" "$TMP/install.out" \
    && pass "legacy smoothrom250-allinone scheduled for removal" || fail "smoothrom250-allinone not scheduled"
[ -f "$MODULES/unrelated-module/module.prop" ] && [ ! -e "$MODULES/unrelated-module/remove" ] \
    && pass "unrelated module untouched" || fail "unrelated module was modified"
[ -f "$STATE/gestures.conf" ] && pass "inactive gesture config seeded" || fail "gesture config missing"
grep -q '^ENABLE=0' "$STATE/gestures.conf" && pass "gestures installed disabled" || fail "gestures not disabled"

mkdir -p "$MODULES/$MODULE_ID"
cp -a "$TMP/aio/." "$MODULES/$MODULE_ID/"

# Seed an old v2.5.x overlay that must be neutralised on the first run.
cmd overlay fabricate --target com.android.systemui --name srom250_legacy \
    com.android.systemui:color/status_bar_clock_color 0xFF000000 >/dev/null 2>&1
cmd overlay enable com.android.shell:srom250_legacy >/dev/null 2>&1

if sh "$MODULES/$MODULE_ID/service.sh" >/dev/null 2>&1; then
    pass "service.sh exited 0"
else
    fail "service.sh failed"
fi
[ "$(ovcount)" -eq "$TOTAL" ] && pass "$TOTAL overlays fabricated" || fail "$(ovcount) overlays fabricated"
[ "$(encount)" -eq "$TOTAL" ] && pass "$TOTAL overlays enabled" || fail "$(encount) overlays enabled"
[ ! -f "$STATE/enabled/srom250_legacy" ] && pass "legacy srom250 overlay disabled" \
    || fail "legacy srom250 overlay left enabled"
wp=$(find "$SDCARD/Pictures/SmoothROM/Wallpapers" -name '*.jpg' 2>/dev/null | wc -l | tr -d ' ')
[ "$wp" -eq 6 ] && pass "6 wallpapers copied to shared storage" || fail "$wp wallpapers copied"
snd=$(find "$SDCARD" -name '*.ogg' 2>/dev/null | wc -l | tr -d ' ')
[ "$snd" -eq 5 ] && pass "5 tones copied to shared storage" || fail "$snd tones copied"
grep -q "boot animation staged" "$LOGF" && pass "boot animation staged" || fail "boot animation not staged"
[ "$(grep -c 'navigation_mode=' "$STATE/settings")" -eq 1 ] \
    && [ "$(grep 'navigation_mode=' "$STATE/settings" | cut -d= -f2)" = "1" ] \
    && pass "gestures untouched while disabled" || fail "disabled gestures modified settings"

# ==========================================================================
echo "== 2. Upgrade (reinstall over v3.0.0) =="
before=$(ovcount)
if MODPATH="$TMP/aio" sh "$TMP/aio/customize.sh" > "$TMP/upgrade.out" 2>&1; then
    pass "reinstall customize.sh exited 0"
else
    fail "reinstall customize.sh failed"
fi
sh "$MODULES/$MODULE_ID/service.sh" >/dev/null 2>&1
after=$(ovcount)
[ "$before" -eq "$after" ] && pass "reinstall is idempotent (no duplicate overlays)" \
    || fail "reinstall added $((after - before)) duplicate overlays"
[ "$(encount)" -eq "$TOTAL" ] && pass "all overlays remain enabled" || fail "$(encount) overlays enabled after upgrade"

# ==========================================================================
echo "== 3. Uninstall =="
printf 'ENABLE=1\nsecure:navigation_mode=2\n' > "$STATE/gestures.conf"
sh "$MODULES/$MODULE_ID/service.sh" >/dev/null 2>&1
nav=$(grep 'navigation_mode=' "$STATE/settings" | cut -d= -f2)
[ "$nav" = "2" ] && pass "opt-in gesture applied" || fail "gesture not applied ($nav)"
if sh "$MODULES/$MODULE_ID/uninstall.sh" >/dev/null 2>&1; then
    pass "uninstall.sh exited 0"
else
    fail "uninstall.sh failed"
fi
[ "$(encount)" -eq 0 ] && pass "all srom300 overlays disabled after uninstall" \
    || fail "$(encount) overlays still enabled after uninstall"
nav=$(grep 'navigation_mode=' "$STATE/settings" | cut -d= -f2)
[ "$nav" = "1" ] && pass "gesture setting restored" || fail "gesture setting not restored ($nav)"
[ -f "$SDCARD/Pictures/SmoothROM/Wallpapers/smoothrom_ios_blue.jpg" ] \
    && pass "user wallpapers kept after uninstall" || fail "user wallpapers deleted"
[ -f "$SDCARD/Notifications/smoothrom_chime.ogg" ] \
    && pass "user tones kept after uninstall" || fail "user tones deleted"
theme=$(grep -F 'theme_customization_overlay_packages=' "$STATE/settings" | cut -d= -f2-)
[ "$theme" = "color_source=home_wallpaper" ] \
    && pass "theme source restored after uninstall" || fail "theme source not restored ($theme)"

# ==========================================================================
echo "== 4. Rollback (reinstall v3.0.0) =="
printf 'ENABLE=0\n' > "$STATE/gestures.conf"
rm -rf "${MODULES:?}/${MODULE_ID:?}"
mkdir -p "$MODULES/$MODULE_ID"
cp -a "$TMP/aio/." "$MODULES/$MODULE_ID/"
if sh "$MODULES/$MODULE_ID/service.sh" >/dev/null 2>&1; then
    pass "rollback service.sh exited 0"
else
    fail "rollback service.sh failed"
fi
[ "$(ovcount)" -eq "$TOTAL" ] && pass "rollback restored $TOTAL overlays" || fail "$(ovcount) overlays after rollback"
[ "$(encount)" -eq "$TOTAL" ] && pass "rollback enabled $TOTAL overlays" || fail "$(encount) overlays enabled after rollback"
nav=$(grep 'navigation_mode=' "$STATE/settings" | cut -d= -f2)
[ "$nav" = "1" ] && pass "rollback kept gestures disabled" || fail "rollback changed navigation_mode to $nav"

printf '\n'
if [ "$FAILED" -eq 0 ]; then
    echo "Lifecycle test passed (install, upgrade, uninstall, rollback)."
    exit 0
fi
echo "$FAILED lifecycle check(s) failed."
exit 1
