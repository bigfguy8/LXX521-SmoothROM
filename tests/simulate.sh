#!/bin/sh
# SmoothROM v3.0.0 runtime simulation.
# Mocks `cmd overlay`, `settings`, `getprop`, `am` and `pidof` to exercise the
# real library logic without a device: pack idempotency, firmware resource
# gating, prefix cleanup, and gesture backup/restore.
set -u
ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT/tests/mock_android.sh"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/srom-sim.XXXXXX") || exit 1
trap 'rm -rf "$TMP"' EXIT

STATE="$TMP/state"
BIN="$TMP/bin"
mkdir -p "$STATE/ov" "$STATE/enabled" "$BIN"
install_mocks "$BIN" "$STATE"
seed_base_resources "$ROOT" "$STATE"
printf 'navigation_mode=1\ntheme_customization_overlay_packages=color_source=home_wallpaper\n' > "$STATE/settings"

export SROM_STATE_DIR="$STATE"
export SROM_RESOURCE_CACHE="$TMP/resource-cache"
export SROM_LOCK_DIR="$TMP/run"
mkdir -p "$SROM_RESOURCE_CACHE" "$SROM_LOCK_DIR"

pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAILED=$((FAILED + 1)); }
FAILED=0
TOTAL=$(awk '/^[[:space:]]*srom_(sysui|fw)(_int)?[[:space:]]/ {print $2}' "$ROOT/lib/srom_lib.sh" \
    | sort -u | wc -l | tr -d ' ')
SB=$(awk '/^srom_pack_statusbar\(\)/ {on=1;next} /^}/ {on=0} on' "$ROOT/lib/srom_lib.sh" \
    | awk '/^[[:space:]]*srom_(sysui|fw)(_int)?[[:space:]]/ {print $2}' | sort -u | wc -l | tr -d ' ')
ovcount() { find "$STATE/ov" -maxdepth 1 -type f -name 'srom300_*' | wc -l | tr -d ' '; }
encount() { find "$STATE/enabled" -maxdepth 1 -type f | wc -l | tr -d ' '; }
prefix_count() { find "$STATE/enabled" -maxdepth 1 -type f -name "$1*" | wc -l | tr -d ' '; }

run_pack_all() {
    ROOT="$ROOT" STATE="$STATE" sh -c '
        . "$ROOT/lib/srom_lib.sh"
        SROM_STATE_DIR="$STATE"
        SROM_LOG_FILE=/dev/null
        export SROM_STATE_DIR SROM_LOG_FILE
        srom_detect_sdk
        srom_pack_all
    ' >/dev/null 2>&1
}

# Seed legacy v2.2.x and v2.7.0 overlays that must be neutralised by v3.0.0.
cmd overlay fabricate --target com.android.systemui --name ios_glass_legacy \
    com.android.systemui:color/status_bar_clock_color 0x1c 0xFF000000 >/dev/null 2>&1
cmd overlay enable com.android.shell:ios_glass_legacy >/dev/null 2>&1
cmd overlay fabricate --target com.android.systemui --name srom270_legacy \
    com.android.systemui:color/status_bar_clock_color 0x1c 0xFF000000 >/dev/null 2>&1
cmd overlay enable com.android.shell:srom270_legacy >/dev/null 2>&1

run_pack_all

n=$(ovcount)
if [ "$n" -eq "$TOTAL" ]; then pass "first run fabricated $TOTAL overlays"; else fail "first run fabricated $n overlays (expected $TOTAL)"; fi

en=$(encount)
if [ "$en" -eq "$TOTAL" ]; then pass "all $TOTAL overlays enabled"; else fail "$en overlays enabled"; fi
if [ -f "$STATE/enabled/ios_glass_legacy" ]; then
    fail "legacy v2.2.x overlay left enabled"
else
    pass "legacy v2.2.x overlay disabled"
fi
if [ -f "$STATE/enabled/srom270_legacy" ]; then
    fail "legacy v2.7.0 overlay left enabled"
else
    pass "legacy v2.7.0 overlay disabled"
fi

# Second run must be a no-op (no new overlays, same enabled set).
run_pack_all
n2=$(ovcount)
[ "$n2" -eq "$TOTAL" ] && pass "second run is idempotent (no duplicate overlays)" || fail "second run created $((n2 - TOTAL)) duplicates"

# Unknown firmware resources must be skipped without failure.
res=$(ROOT="$ROOT" STATE="$STATE" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    srom_detect_sdk
    srom_sysui sim_missing color/definitely_absent 0xFF123456
    echo "rc=$?"
' 2>/dev/null | tail -n1)
[ "$res" = "rc=0" ] && pass "missing resource skipped safely" || fail "missing resource returned $res"
[ -f "$STATE/ov/sim_missing" ] && fail "overlay created for missing resource" || pass "no overlay for missing resource"

# Prefix cleanup disables only the requested pack.
ROOT="$ROOT" STATE="$STATE" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    srom_disable_prefix srom300_sb_
' >/dev/null 2>&1
sb=$(prefix_count srom300_sb_)
others=$(find "$STATE/enabled" -maxdepth 1 -type f ! -name 'srom300_sb_*' | wc -l | tr -d ' ')
[ "$sb" -eq 0 ] && pass "prefix cleanup removed status bar overlays" || fail "$sb status bar overlays still enabled"
[ "$others" -eq "$((TOTAL - SB))" ] && pass "prefix cleanup left other overlays untouched" || fail "$others non-statusbar overlays remain (expected $((TOTAL - SB)))"

# disabled.conf: a listed pack is skipped and its overlays stay disabled.
printf 'statusbar\n' > "$STATE/disabled.conf"
run_pack_all
d=$(prefix_count srom300_sb_)
[ "$d" -eq 0 ] && pass "disabled.conf keeps status bar disabled" || fail "$d status bar overlays re-enabled"
tot=$(encount)
[ "$tot" -eq "$((TOTAL - SB))" ] && pass "disabled.conf leaves other packs enabled" || fail "$tot overlays enabled with statusbar disabled"

# Removing the entry re-enables the pack on the next run.
rm -f "$STATE/disabled.conf"
run_pack_all
tot=$(encount)
[ "$tot" -eq "$TOTAL" ] && pass "removing disabled.conf restores all $TOTAL" || fail "$tot overlays enabled after re-enable"

# Gesture config: ENABLE=0 must not touch settings.
printf 'ENABLE=0\nsecure:navigation_mode=2\n' > "$STATE/gestures.conf"
ROOT="$ROOT" STATE="$STATE" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    srom_gesture_config "$STATE/gestures.conf" srom300_gestures
' >/dev/null 2>&1
v=$(grep -F 'navigation_mode=' "$STATE/settings" | cut -d= -f2)
[ "$v" = "1" ] && pass "ENABLE=0 leaves settings untouched" || fail "ENABLE=0 changed navigation_mode to $v"

# Gesture config: ENABLE=1 applies and backs up.
printf 'ENABLE=1\nsecure:navigation_mode=2\n' > "$STATE/gestures.conf"
ROOT="$ROOT" STATE="$STATE" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    srom_gesture_config "$STATE/gestures.conf" srom300_gestures
' >/dev/null 2>&1
v=$(grep -F 'navigation_mode=' "$STATE/settings" | cut -d= -f2)
[ "$v" = "2" ] && pass "ENABLE=1 applies navigation_mode=2" || fail "ENABLE=1 produced navigation_mode=$v"
[ -f "$STATE/backup/srom300_gestures.navigation_mode" ] && pass "original value backed up" || fail "backup file missing"
bv=$(cat "$STATE/backup/srom300_gestures.navigation_mode" 2>/dev/null)
[ "$bv" = "1" ] && pass "backup contains original value" || fail "backup contains '$bv'"

# Uninstall restore.
ROOT="$ROOT" STATE="$STATE" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    srom_setting_restore_all srom300_gestures
' >/dev/null 2>&1
v=$(grep -F 'navigation_mode=' "$STATE/settings" | cut -d= -f2)
[ "$v" = "1" ] && pass "uninstall restored navigation_mode=1" || fail "restore produced navigation_mode=$v"
[ -f "$STATE/backup/srom300_gestures.navigation_mode" ] && fail "backup not cleaned" || pass "backup cleaned after restore"

# Theme-source backup/restore (written by srom_fix_dynamic_palette).
t=$(grep -F 'theme_customization_overlay_packages=' "$STATE/settings" | cut -d= -f2-)
[ "$t" = "{}" ] && pass "wallpaper theme source cleared" || fail "theme source is '$t'"
[ -f "$STATE/backup/srom300_theme.theme_customization_overlay_packages" ] \
    && pass "theme source backed up" || fail "theme source backup missing"
ROOT="$ROOT" STATE="$STATE" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    srom_setting_restore_all srom300_theme
' >/dev/null 2>&1
t=$(grep -F 'theme_customization_overlay_packages=' "$STATE/settings" | cut -d= -f2-)
[ "$t" = "color_source=home_wallpaper" ] && pass "theme source restored" || fail "theme source restore produced '$t'"

printf '\n'
[ "$FAILED" -eq 0 ] && { echo "Runtime simulation passed."; exit 0; }
echo "$FAILED simulation check(s) failed."
exit 1
