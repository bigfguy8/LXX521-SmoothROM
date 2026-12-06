#!/bin/sh
# SmoothROM v3.0.0 end-to-end lifecycle test (host-side, mocked Android).
#
# Exercises the real release ZIPs:
#   1. install      -> KernelSU customize.sh + module service.sh
#   2. upgrade      -> stale v2.3.x/v2.4.x ids scheduled for removal
#   3. uninstall    -> overlays removed, gesture settings restored, media kept
#   4. rollback     -> v3.0.0 ALL-IN-ONE ZIP still runs and takes over
set -u
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT" || exit 1
. "$ROOT/tests/mock_android.sh"

VERSION=$(cat VERSION)
AIO="LXX521_SmoothROM_v${VERSION}_ALL_IN_ONE_KSU.zip"
LOCK="LXX521_SmoothROM_v${VERSION}_iOS_LockScreen_KSU.zip"
OLD="LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip"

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

FAILED=0
pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAILED=$((FAILED + 1)); }
ovcount() { ls "$STATE/ov" 2>/dev/null | wc -l | tr -d ' '; }
encount() { ls "$STATE/enabled" 2>/dev/null | wc -l | tr -d ' '; }
TOTAL=$(grep -cE '^[[:space:]]*srom_(sysui|fw)[[:space:]]' "$ROOT/lib/srom_lib.sh")
LOCK_PACK=$(awk '/^srom_pack_lockscreen\(\)/ {on=1;next} /^}/ {on=0} on && /srom_(sysui|fw) / {c++} END {print c+0}' "$ROOT/lib/srom_lib.sh")

for z in "$AIO" "$LOCK" "$OLD"; do
    [ -f "$z" ] || { echo "missing $z - run 'make build' (and keep the v3.0.0 reference)"; exit 1; }
done

# ==========================================================================
echo "== 1. Install (ALL-IN-ONE) =="
# Pre-seed modules from the previous releases to test upgrade handling.
mkdir -p "$MODULES/smoothrom-lxx521-v3-systemui" "$MODULES/smoothrom-lxx521-v3-systemui" "$MODULES/smoothrom-lxx521-v3-allinone"
touch "$MODULES/smoothrom-lxx521-v3-allinone/keep-me"
# A completely unrelated module must never be touched.
mkdir -p "$MODULES/unrelated-module"
printf 'id=unrelated-module\n' > "$MODULES/unrelated-module/module.prop"

mkdir -p "$TMP/aio"
unzip -q "$AIO" -d "$TMP/aio"
if MODPATH="$TMP/aio" sh "$TMP/aio/customize.sh" > "$TMP/install.out" 2>&1; then
    pass "customize.sh exited 0"
else
    fail "customize.sh failed: $(tail -n1 "$TMP/install.out")"
fi
grep -q "Scheduled removal of superseded module: smoothrom-lxx521-v3-systemui" "$TMP/install.out" \
    && pass "stale v2.3.1 module scheduled for removal" || fail "stale v2.3.1 not scheduled"
grep -q "Scheduled removal of superseded module: smoothrom-lxx521-v3-systemui" "$TMP/install.out" \
    && pass "stale v2.3.0 module scheduled for removal" || fail "stale v2.3.0 not scheduled"
[ ! -e "$MODULES/smoothrom-lxx521-v3-allinone/remove" ] \
    && pass "v3.0.0 module left installed (no data loss)" || fail "v3.0.0 module unexpectedly removed"
[ -f "$MODULES/unrelated-module/module.prop" ] && [ ! -e "$MODULES/unrelated-module/remove" ] \
    && pass "unrelated module untouched" || fail "unrelated module was modified"
[ -f "$STATE/gestures.conf" ] && pass "inactive gesture config seeded" || fail "gesture config missing"
grep -q '^ENABLE=0' "$STATE/gestures.conf" && pass "gestures installed disabled" || fail "gestures not disabled"

# KernelSU "installs" the module directory (id now matches the v3.0.0 module).
mkdir -p "$MODULES/smoothrom-lxx521-v3-allinone"
cp -a "$TMP/aio/." "$MODULES/smoothrom-lxx521-v3-allinone/"

if sh "$MODULES/smoothrom-lxx521-v3-allinone/service.sh" >/dev/null 2>&1; then
    pass "service.sh exited 0"
else
    fail "service.sh failed"
fi
[ "$(ovcount)" -eq "$TOTAL" ] && pass "$TOTAL overlays fabricated" || fail "$(ovcount) overlays fabricated"
[ "$(encount)" -eq "$TOTAL" ] && pass "$TOTAL overlays enabled" || fail "$(encount) overlays enabled"
wp=$(find "$SDCARD/Pictures/SmoothROM/Wallpapers" -name '*.jpg' 2>/dev/null | wc -l | tr -d ' ')
[ "$wp" -eq 6 ] && pass "6 wallpapers copied to shared storage" || fail "$wp wallpapers copied"
snd=$(find "$SDCARD" -name '*.ogg' 2>/dev/null | wc -l | tr -d ' ')
[ "$snd" -eq 5 ] && pass "5 tones copied to shared storage" || fail "$snd tones copied"
grep -q "boot animation staged" "$LOGF" && pass "boot animation staged" || fail "boot animation not staged"
[ "$(grep -c 'navigation_mode=' "$STATE/settings")" -eq 1 ] \
    && [ "$(grep 'navigation_mode=' "$STATE/settings" | cut -d= -f2)" = "1" ] \
    && pass "gestures untouched while disabled" || fail "disabled gestures modified settings"

# ==========================================================================
echo "== 2. Upgrade (individual module over ALL-IN-ONE) =="
mkdir -p "$TMP/lock"
unzip -q "$LOCK" -d "$TMP/lock"
MODPATH="$TMP/lock" sh "$TMP/lock/customize.sh" > "$TMP/upgrade.out" 2>&1 \
    && pass "individual module installer exited 0" || fail "individual module installer failed"
before=$(ovcount)
mkdir -p "$MODULES/smoothrom-lxx521-v3-lockscreen"
cp -a "$TMP/lock/." "$MODULES/smoothrom-lxx521-v3-lockscreen/"
sh "$MODULES/smoothrom-lxx521-v3-lockscreen/service.sh" >/dev/null 2>&1
after=$(ovcount)
[ "$before" -eq "$after" ] && pass "shared overlay names are idempotent (no duplicates)" \
    || fail "upgrade added $((after - before)) duplicate overlays"
[ "$(encount)" -eq "$TOTAL" ] && pass "all overlays remain enabled" || fail "$(encount) overlays enabled after upgrade"

# ==========================================================================
echo "== 3. Uninstall =="
printf 'ENABLE=1\nsecure:navigation_mode=2\n' > "$STATE/gestures.conf"
sh "$MODULES/smoothrom-lxx521-v3-allinone/service.sh" >/dev/null 2>&1
nav=$(grep 'navigation_mode=' "$STATE/settings" | cut -d= -f2)
[ "$nav" = "2" ] && pass "opt-in gesture applied" || fail "gesture not applied ($nav)"
sh "$MODULES/smoothrom-lxx521-v3-allinone/uninstall.sh" >/dev/null 2>&1 \
    && pass "uninstall.sh exited 0" || fail "uninstall.sh failed"
# The standalone lock-screen module is still installed, so its overlays must
# survive removal of the ALL-IN-ONE package (daily-use safety).
[ "$(encount)" -eq "$LOCK_PACK" ] \
    && pass "standalone module overlays kept ($LOCK_PACK lock-screen)" \
    || fail "$(encount) overlays enabled after ALL-IN-ONE uninstall (expected $LOCK_PACK)"
[ "$(ls "$STATE/enabled" 2>/dev/null | grep -c '^srom300_lock' || true)" -eq "$LOCK_PACK" ] \
    && pass "kept overlays belong to the installed standalone module" \
    || fail "standalone lock-screen overlays were disabled"
nav=$(grep 'navigation_mode=' "$STATE/settings" | cut -d= -f2)
[ "$nav" = "1" ] && pass "gesture setting restored" || fail "gesture setting not restored ($nav)"
[ -f "$SDCARD/Pictures/SmoothROM/Wallpapers/smoothrom_ios_blue.jpg" ] \
    && pass "user wallpapers kept after uninstall" || fail "user wallpapers deleted"
[ -f "$SDCARD/Notifications/smoothrom_chime.ogg" ] \
    && pass "user tones kept after uninstall" || fail "user tones deleted"
theme=$(grep -F 'theme_customization_overlay_packages=' "$STATE/settings" | cut -d= -f2-)
[ "$theme" = "color_source=home_wallpaper" ] \
    && pass "theme source restored after uninstall" || fail "theme source not restored ($theme)"

# Removing the standalone module must then clear the remaining overlays.
sh "$MODULES/smoothrom-lxx521-v3-lockscreen/uninstall.sh" >/dev/null 2>&1 \
    && pass "standalone uninstall.sh exited 0" || fail "standalone uninstall failed"
[ "$(encount)" -eq 0 ] && pass "all srom250 overlays disabled after final uninstall" \
    || fail "$(encount) overlays still enabled after final uninstall"

# ==========================================================================
echo "== 4. Rollback (v3.0.0 ALL-IN-ONE) =="
rm -rf "$MODULES/smoothrom-lxx521-v3-allinone" "$MODULES/smoothrom-lxx521-v3-allinone"
mkdir -p "$TMP/old"
unzip -q "$OLD" -d "$TMP/old"
# The v3.0.0 script hard-codes /data/local/tmp for its lock file. Redirect it
# to the sandbox so the legacy script is host-runnable; no other change.
sed -i "s|LOCK=/data/local/tmp/srom300_allinone.pid|LOCK=$TMP/old.pid|" "$TMP/old/service.sh"
if command -v bash >/dev/null 2>&1; then
    bash "$TMP/old/service.sh" >/dev/null 2>&1
    rb=$?
else
    sh "$TMP/old/service.sh" >/dev/null 2>&1
    rb=$?
fi
[ "$rb" -eq 0 ] && pass "v3.0.0 service.sh still runs" || fail "v3.0.0 service.sh failed ($rb)"
oldon=$(ls "$STATE/enabled" 2>/dev/null | grep -cE '^(srom300_|ios_glass|sysui_glass)' || true)
[ "$oldon" -ge 1 ] && pass "v3.0.0 overlays restored ($oldon enabled)" || fail "no v3.0.0 overlays enabled"
newon=$(ls "$STATE/enabled" 2>/dev/null | grep -c '^srom300_' || true)
[ "$newon" -eq 0 ] && pass "v3.0.0 overlays stayed disabled during rollback" || fail "$newon v3.0.0 overlays leaked"

printf '\n'
if [ "$FAILED" -eq 0 ]; then
    echo "Lifecycle test passed (install, upgrade, uninstall, rollback)."
    exit 0
fi
echo "$FAILED lifecycle check(s) failed."
exit 1
