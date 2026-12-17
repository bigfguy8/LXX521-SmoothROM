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
TOTAL=$(awk '/^[[:space:]]*srom_(sysui|fw)(_int|_dim)?[[:space:]]/ {print $2}' "$ROOT/lib/srom_lib.sh" \
    | sort -u | wc -l | tr -d ' ')
SB=$(awk '/^srom_pack_statusbar\(\)/ {on=1;next} /^}/ {on=0} on' "$ROOT/lib/srom_lib.sh" \
    | awk '/^[[:space:]]*srom_(sysui|fw)(_int|_dim)?[[:space:]]/ {print $2}' | sort -u | wc -l | tr -d ' ')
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

# Six dynamic-palette overlays are enabled before SmoothROM runs. They must be
# recorded, disabled, and later restored by uninstall or palette opt-out.
DYNAMIC_PAIRS=" \
dyn_systemui_neutral|com.android.systemui:neutral \
dyn_systemui_accent|com.android.systemui:accent \
dyn_systemui_dynamic|com.android.systemui:dynamic \
dyn_android_neutral|android:neutral \
dyn_android_accent|android:accent \
dyn_android_dynamic|android:dynamic"

seed_dynamic() {
    pair=$1
    name=${pair%%|*}
    id=${pair#*|}
    printf 'android|color/dynamic_seed|0xffffffff|0x1c|%s\n' "$id" > "$STATE/ov/$name"
    : > "$STATE/enabled/$name"
}

for pair in $DYNAMIC_PAIRS; do seed_dynamic "$pair"; done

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

# Dynamic palette: every initially enabled overlay is disabled and recorded.
dyn_off=0; dyn_marked=0
for pair in $DYNAMIC_PAIRS; do
    name=${pair%%|*}; id=${pair#*|}
    [ -f "$STATE/enabled/$name" ] || dyn_off=$((dyn_off + 1))
    [ -f "$STATE/backup/dynamic.$id" ] && dyn_marked=$((dyn_marked + 1))
done
[ "$dyn_off" -eq 6 ] && pass "6 dynamic-palette overlays disabled" \
    || fail "$dyn_off/6 dynamic-palette overlays disabled"
[ "$dyn_marked" -eq 6 ] && pass "6 dynamic-palette states recorded" \
    || fail "$dyn_marked/6 dynamic-palette states recorded"

# Colour-only module: the firmware's `cmd overlay fabricate` rejects encoded
# types below 16, so no dimension overlays may be fabricated. (srom300_fw_sdim*
# are surface-dim colour tints, not dimension overrides.)
dim_left=$(find "$STATE/ov" -maxdepth 1 -type f \
    \( -name 'srom300_nav_height' -o -name 'srom300_dim_*' \) | wc -l | tr -d ' ')
[ "$dim_left" -eq 0 ] && pass "no dimension overlays fabricated (colour-only)" \
    || fail "$dim_left dimension overlays fabricated"

# srom_init must retry while the overlay service comes up (KernelSU can exec
# service.sh before system_server serves `cmd overlay`).
if grep -q '_oi_try' "$ROOT/lib/srom_lib.sh"; then
    pass "srom_init waits/retries for the overlay service"
else
    fail "srom_init has no overlay-service retry (boot race regression)"
fi

# A marker left by an interrupted run must still restore its overlay.
printf 'enabled\n' > "$STATE/backup/dynamic.com.android.systemui:neutral"
ROOT="$ROOT" STATE="$STATE" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    SROM_CHANGED=0
    srom_restore_dynamic_palette
    echo "changed=$SROM_CHANGED"
' >/dev/null 2>&1
[ -f "$STATE/enabled/dyn_systemui_neutral" ] \
    && [ ! -f "$STATE/backup/dynamic.com.android.systemui:neutral" ] \
    && pass "interrupted dynamic-palette state restores safely" \
    || fail "interrupted dynamic-palette state was not restored"

# Dynamic-only changes must request a SystemUI reload.
for pair in $DYNAMIC_PAIRS; do
    name=${pair%%|*}; id=${pair#*|}
    rm -f "$STATE/backup/dynamic.$id"
    cmd overlay enable "$id" >/dev/null 2>&1
    : > "$STATE/enabled/$name"
done
settings put secure theme_customization_overlay_packages '{}' >/dev/null 2>&1
res=$(ROOT="$ROOT" STATE="$STATE" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    SROM_CHANGED=0
    srom_fix_dynamic_palette
    echo "changed=$SROM_CHANGED"
' 2>/dev/null | tail -n1)
[ "$res" = "changed=1" ] && pass "dynamic-only change sets SROM_CHANGED" \
    || fail "dynamic-only change returned $res"

# Second run must be a no-op (no new overlays, same enabled set).
run_pack_all
n2=$(ovcount)
[ "$n2" -eq "$TOTAL" ] && pass "second run is idempotent (no duplicate overlays)" || fail "second run created $((n2 - TOTAL)) duplicates"

# A fully converged run must not request a SystemUI reload.
res=$(ROOT="$ROOT" STATE="$STATE" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    SROM_CHANGED=0
    srom_pack_all
    echo "changed=$SROM_CHANGED"
' 2>/dev/null | tail -n1)
[ "$res" = "changed=0" ] && pass "converged run requests no SystemUI reload" \
    || fail "converged run returned $res"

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

# Android 15 prints disabled overlays as "---"; prefix cleanup must still find
# them and clear their resource-cache entries on uninstall/opt-out.
cmd overlay fabricate --target com.android.systemui --name srom300_sb_disabled \
    com.android.systemui:color/status_bar_clock_color 0x1c 0xff000000 >/dev/null 2>&1
: > "$SROM_RESOURCE_CACHE/com.android.shell-srom300_sb_disabled-test"
ROOT="$ROOT" STATE="$STATE" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    srom_disable_prefix srom300_sb_
' >/dev/null 2>&1
[ ! -e "$SROM_RESOURCE_CACHE/com.android.shell-srom300_sb_disabled-test" ] \
    && pass "disabled (---) overlays are cleaned by prefix" \
    || fail "disabled (---) overlay cache entry left behind"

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

# Uninstall also restores the dynamic-palette overlays that were disabled.
ROOT="$ROOT" STATE="$STATE" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    srom_restore_dynamic_palette
' >/dev/null 2>&1
dyn_on=0; dyn_left=0
for pair in $DYNAMIC_PAIRS; do
    name=${pair%%|*}; id=${pair#*|}
    [ -f "$STATE/enabled/$name" ] && dyn_on=$((dyn_on + 1))
    [ -f "$STATE/backup/dynamic.$id" ] && dyn_left=$((dyn_left + 1))
done
[ "$dyn_on" -eq 6 ] && pass "uninstall re-enabled 6 dynamic-palette overlays" \
    || fail "$dyn_on/6 dynamic-palette overlays re-enabled"
[ "$dyn_left" -eq 0 ] && pass "dynamic-palette markers cleaned after restore" \
    || fail "$dyn_left dynamic-palette markers left behind"

# Palette opt-out restores both the theme setting and dynamic overlays.
run_pack_all
t=$(grep -F 'theme_customization_overlay_packages=' "$STATE/settings" | cut -d= -f2-)
[ "$t" = "{}" ] && pass "palette reapply cleared theme source again" \
    || fail "palette reapply produced theme source '$t'"
printf 'palette\n' > "$STATE/disabled.conf"
run_pack_all
t=$(grep -F 'theme_customization_overlay_packages=' "$STATE/settings" | cut -d= -f2-)
dyn_on=0; dyn_left=0
for pair in $DYNAMIC_PAIRS; do
    name=${pair%%|*}; id=${pair#*|}
    [ -f "$STATE/enabled/$name" ] && dyn_on=$((dyn_on + 1))
    [ -f "$STATE/backup/dynamic.$id" ] && dyn_left=$((dyn_left + 1))
done
fw=$(prefix_count srom300_fw_)
[ "$t" = "color_source=home_wallpaper" ] && pass "palette opt-out restored theme source" \
    || fail "palette opt-out produced theme source '$t'"
[ "$dyn_on" -eq 6 ] && [ "$dyn_left" -eq 0 ] && pass "palette opt-out restored dynamic overlays" \
    || fail "palette opt-out restored $dyn_on overlays, $dyn_left markers remain"
[ "$fw" -eq 0 ] && pass "palette opt-out disabled framework tints" \
    || fail "$fw framework tints still enabled after opt-out"
rm -f "$STATE/disabled.conf"

# Orphaned v2.4.x-v2.9.x backups are adopted only while the live value still
# matches what the old module applied. This covers an interrupted migration
# where KernelSU never ran the legacy uninstall hook.
L1="$TMP/legacy-adopt"
mkdir -p "$L1/backup" "$L1/ov" "$L1/enabled"
printf 'navigation_mode=2\ntheme_customization_overlay_packages={}\n' > "$L1/settings"
printf 'color_source=home_wallpaper' > "$L1/backup/srom240_theme.theme_customization_overlay_packages"
printf '1' > "$L1/backup/srom240_gestures.navigation_mode"
res=$(MOCK_STATE="$L1" ROOT="$ROOT" STATE="$L1" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    SROM_CHANGED=0
    srom_adopt_legacy_backups
    echo "changed=$SROM_CHANGED"
' 2>/dev/null | tail -n1)
t=$(grep -F 'theme_customization_overlay_packages=' "$L1/settings" | cut -d= -f2-)
nav=$(grep -F 'navigation_mode=' "$L1/settings" | cut -d= -f2)
[ "$res" = "changed=1" ] && [ "$t" = "color_source=home_wallpaper" ] && [ "$nav" = "1" ] \
    && pass "orphaned legacy settings adopted on first boot" \
    || fail "legacy adoption produced changed=${res#changed=} theme='$t' nav='$nav'"
[ ! -f "$L1/backup/srom240_theme.theme_customization_overlay_packages" ] \
    && [ ! -f "$L1/backup/srom240_gestures.navigation_mode" ] \
    && pass "adopted legacy backups cleaned" \
    || fail "adopted legacy backups left behind"

# v2.9.0-specific backups: srom280/srom290 gestures and srom240 theme.
L1B="$TMP/legacy-adopt-290"
mkdir -p "$L1B/backup" "$L1B/ov" "$L1B/enabled"
printf 'navigation_mode=2\ntheme_customization_overlay_packages={}\n' > "$L1B/settings"
printf 'color_source=home_wallpaper' > "$L1B/backup/srom240_theme.theme_customization_overlay_packages"
printf '1' > "$L1B/backup/srom280_gestures.navigation_mode"
printf '1' > "$L1B/backup/srom290_gestures.navigation_mode"
res=$(MOCK_STATE="$L1B" ROOT="$ROOT" STATE="$L1B" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    SROM_CHANGED=0
    srom_adopt_legacy_backups
    echo "changed=$SROM_CHANGED"
' 2>/dev/null | tail -n1)
t=$(grep -F 'theme_customization_overlay_packages=' "$L1B/settings" | cut -d= -f2-)
nav=$(grep -F 'navigation_mode=' "$L1B/settings" | cut -d= -f2)
[ "$res" = "changed=1" ] && [ "$t" = "color_source=home_wallpaper" ] && [ "$nav" = "1" ] \
    && pass "orphaned v2.8/v2.9 backups adopted on first boot" \
    || fail "v2.8/v2.9 adoption produced changed=${res#changed=} theme='$t' nav='$nav'"
[ ! -f "$L1B/backup/srom240_theme.theme_customization_overlay_packages" ] \
    && [ ! -f "$L1B/backup/srom280_gestures.navigation_mode" ] \
    && [ ! -f "$L1B/backup/srom290_gestures.navigation_mode" ] \
    && pass "v2.8/v2.9 legacy backups reconciled" \
    || fail "v2.8/v2.9 legacy backups left behind"

# A value changed after the old module was removed belongs to the user.
L2="$TMP/legacy-user"
mkdir -p "$L2/backup" "$L2/ov" "$L2/enabled"
printf 'navigation_mode=3\ntheme_customization_overlay_packages=color_source=user_choice\n' > "$L2/settings"
printf 'color_source=home_wallpaper' > "$L2/backup/srom240_theme.theme_customization_overlay_packages"
printf '1' > "$L2/backup/srom240_gestures.navigation_mode"
printf '1' > "$L2/backup/srom280_gestures.navigation_mode"
printf '1' > "$L2/backup/srom290_gestures.navigation_mode"
MOCK_STATE="$L2" ROOT="$ROOT" STATE="$L2" sh -c '
    . "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
    srom_adopt_legacy_backups
' >/dev/null 2>&1
t=$(grep -F 'theme_customization_overlay_packages=' "$L2/settings" | cut -d= -f2-)
nav=$(grep -F 'navigation_mode=' "$L2/settings" | cut -d= -f2)
[ "$t" = "color_source=user_choice" ] && [ "$nav" = "3" ] \
    && pass "user-owned settings survive legacy adoption" \
    || fail "legacy adoption overwrote user settings (theme='$t' nav='$nav')"
[ -f "$L2/backup/srom240_theme.theme_customization_overlay_packages" ] \
    && [ -f "$L2/backup/srom240_gestures.navigation_mode" ] \
    && [ -f "$L2/backup/srom280_gestures.navigation_mode" ] \
    && [ -f "$L2/backup/srom290_gestures.navigation_mode" ] \
    && pass "unmatched legacy backups are kept for recovery" \
    || fail "unmatched legacy backups were deleted"

# Exercise the real v2.4.x/v2.5.x ALL-IN-ONE uninstall hook.
L3="$TMP/legacy-hook"
OLD_MOD="$TMP/legacy-module"
OLD_MODS="$TMP/legacy-modules"
mkdir -p "$L3/backup" "$L3/ov" "$L3/enabled" "$OLD_MOD/system/bin" "$OLD_MODS"
printf 'navigation_mode=2\ntheme_customization_overlay_packages={}\n' > "$L3/settings"
printf 'color_source=home_wallpaper' > "$L3/backup/srom240_theme.theme_customization_overlay_packages"
printf '1' > "$L3/backup/srom240_gestures.navigation_mode"
cp "$ROOT/archive/modules/all-in-one-v240/uninstall.sh" "$OLD_MOD/uninstall.sh"
cp "$ROOT/lib/srom_lib.sh" "$OLD_MOD/system/bin/srom_lib.sh"
MOCK_STATE="$L3" cmd overlay fabricate --target com.android.systemui \
    --name srom250_sysui_legacy com.android.systemui:color/status_bar_clock_color 0x1c 0xFF000000 >/dev/null 2>&1
MOCK_STATE="$L3" cmd overlay enable com.android.shell:srom250_sysui_legacy >/dev/null 2>&1
MOCK_STATE="$L3" cmd overlay fabricate --target com.android.systemui \
    --name srom250_lock_legacy com.android.systemui:color/status_bar_clock_color 0x1c 0xFF000000 >/dev/null 2>&1
MOCK_STATE="$L3" cmd overlay enable com.android.shell:srom250_lock_legacy >/dev/null 2>&1
if MOCK_STATE="$L3" MODDIR="$OLD_MOD" SROM_STATE_DIR="$L3" \
        SMOOTHROM_MODULES_DIR="$OLD_MODS" SROM_LOG_FILE=/dev/null \
        sh "$OLD_MOD/uninstall.sh" >/dev/null 2>&1; then
    pass "legacy v2.4/v2.5 uninstall hook exits 0"
else
    fail "legacy uninstall hook failed"
fi
[ ! -f "$L3/enabled/srom250_sysui_legacy" ] && [ ! -f "$L3/enabled/srom250_lock_legacy" ] \
    && pass "legacy uninstall hook disables its overlays" \
    || fail "legacy uninstall hook left overlays enabled"
t=$(grep -F 'theme_customization_overlay_packages=' "$L3/settings" | cut -d= -f2-)
nav=$(grep -F 'navigation_mode=' "$L3/settings" | cut -d= -f2)
[ "$t" = "color_source=home_wallpaper" ] && [ "$nav" = "1" ] \
    && pass "legacy uninstall hook restores its backups" \
    || fail "legacy uninstall restore produced theme='$t' nav='$nav'"

# SystemUI crash guard: restarts are throttled and module disables itself.
GR="$TMP/guard"
mkdir -p "$GR/state" "$GR/mod"
res=$(ROOT="$ROOT" GR="$GR" sh -c '
    . "$ROOT/lib/srom_lib.sh"
    SROM_STATE_DIR="$GR/state"; SROM_LOG_FILE=/dev/null
    MODDIR="$GR/mod"
    SROM_SYSUI_MAX_RESTARTS=2; SROM_SYSUI_RESTART_WINDOW=600
    SROM_SYSUI_GUARD_FILE="$GR/state/restarts"; export SROM_SYSUI_GUARD_FILE
    srom_sysui_guard_blocked && echo initial-blocked
    srom_sysui_guard_record
    srom_sysui_guard_record
    srom_sysui_guard_blocked && echo blocked
    echo "count=$(srom_sysui_guard_count)"
    [ -f "$GR/mod/disable" ] && echo disabled
    SROM_SYSUI_GUARD_FILE="$GR/state/custom-restarts"
    export SROM_SYSUI_GUARD_FILE
    srom_sysui_guard_record
    [ -s "$GR/state/custom-restarts" ] && echo custom-file-ok
' 2>/dev/null)
case "$res" in
    initial-blocked*|*initial-blocked*)
        fail "SystemUI guard blocked before restart threshold" ;;
    *blocked*count=2*disabled*custom-file-ok*)
        pass "SystemUI crash guard blocks after threshold and writes disable marker" ;;
    *)
        fail "SystemUI crash guard unexpected output: $res" ;;
esac

printf '\n'
[ "$FAILED" -eq 0 ] && { echo "Runtime simulation passed."; exit 0; }
echo "$FAILED simulation check(s) failed."
exit 1
