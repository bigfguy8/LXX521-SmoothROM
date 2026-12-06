#!/bin/sh
# SmoothROM v2.5.0 static validation suite. Exits non-zero on any failure.
set -u
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT" || exit 1

FAILED=0
pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAILED=$((FAILED + 1)); }
section() { printf '\n== %s ==\n' "$1"; }

MODULES="smoothrom-lxx521-v3-systemui smoothrom-lxx521-v3-lockscreen smoothrom-lxx521-v3-statusbar \
smoothrom-lxx521-v3-controlcenter smoothrom-lxx521-v3-battery smoothrom-lxx521-v3-visual \
smoothrom-lxx521-v3-soundanim smoothrom-lxx521-v3-gestures all-in-one-v240"

# --------------------------------------------------------------------------
section "Shell syntax"
# --------------------------------------------------------------------------
for f in lib/srom_lib.sh tests/run.sh tests/check_zips.sh tests/simulate.sh tests/lifecycle.sh tests/mock_android.sh; do
    if sh -n "$f" 2>/dev/null; then pass "$f"; else fail "$f (syntax)"; fi
done
for m in $MODULES; do
    for f in "$m"/service.sh "$m"/customize.sh "$m"/uninstall.sh "$m"/install-fonts.sh; do
        [ -f "modules/$f" ] || continue
        if sh -n "modules/$f" 2>/dev/null; then pass "modules/$f"; else fail "modules/$f (syntax)"; fi
    done
done

# --------------------------------------------------------------------------
section "Module layout and metadata"
# --------------------------------------------------------------------------
for m in $MODULES; do
    dir="modules/$m"
    for req in module.prop service.sh customize.sh uninstall.sh; do
        if [ -f "$dir/$req" ]; then pass "$m/$req"; else fail "$m/$req missing"; fi
    done
    if [ ! -f "$dir/module.prop" ]; then continue; fi

    id=$(sed -n 's/^id=//p' "$dir/module.prop" | head -n1)
    name=$(sed -n 's/^name=//p' "$dir/module.prop" | head -n1)
    ver=$(sed -n 's/^version=//p' "$dir/module.prop" | head -n1)
    vc=$(sed -n 's/^versionCode=//p' "$dir/module.prop" | head -n1)
    desc=$(sed -n 's/^description=//p' "$dir/module.prop" | head -n1)

    case "$id" in
        ""|*[!a-z0-9._-]*) fail "$m: invalid id '$id'" ;;
        *) pass "$m: id=$id" ;;
    esac
    [ -n "$name" ] || fail "$m: empty name"
    [ "$ver" = "v2.5.0" ] && pass "$m: version=v2.5.0" || fail "$m: version '$ver' != v2.5.0"
    [ "$vc" = "2500" ] && pass "$m: versionCode=2500" || fail "$m: versionCode '$vc' != 2500"
    [ -n "$desc" ] || fail "$m: empty description"
done

# --------------------------------------------------------------------------
section "Shared library contract"
# --------------------------------------------------------------------------
for fn in srom_log srom_detect_sdk srom_wait_boot srom_init srom_sysui srom_fw \
          srom_style_load srom_fix_dynamic_palette srom_disable_prefix srom_finish \
          srom_setting_apply srom_setting_restore_all srom_gesture_config \
          srom_cleanup_legacy srom_module_installed srom_pack_disabled \
          srom_sync_dir srom_pack_palette srom_pack_systemui srom_pack_lockscreen \
          srom_pack_statusbar srom_pack_controlcenter srom_pack_battery \
          srom_pack_notifications srom_pack_volume srom_pack_power srom_pack_brightness \
          srom_pack_navbar srom_pack_dialogs srom_pack_all; do
    if grep -q "^$fn()" lib/srom_lib.sh; then pass "lib: $fn"; else fail "lib: $fn missing"; fi
done

for m in $MODULES; do
    callers=$(cat "modules/$m"/service.sh "modules/$m"/uninstall.sh 2>/dev/null || true)
    for fn in $(printf '%s\n' "$callers" | grep -oE 'srom_pack_[a-z]+|srom_gesture_config|srom_sync_dir|srom_setting_restore_all' | sort -u); do
        if grep -q "^$fn()" lib/srom_lib.sh; then
            pass "$m -> $fn"
        else
            fail "$m calls undefined $fn"
        fi
    done
done

# --------------------------------------------------------------------------
section "Dynamic palette disable-list parity"
# --------------------------------------------------------------------------
# Dynamic colour extraction can create overlays for both the SystemUI package
# and the framework package. Both sets must be disabled, otherwise an
# android:* overlay keeps overriding the SmoothROM palette.
for overlay in \
    com.android.systemui:neutral com.android.systemui:accent com.android.systemui:dynamic \
    android:neutral android:accent android:dynamic; do
    if grep -q -- "$overlay" lib/srom_lib.sh; then
        pass "lib disables $overlay"
    else
        fail "lib does not disable $overlay"
    fi
done

# --------------------------------------------------------------------------
section "Overlay name / resource uniqueness"
# --------------------------------------------------------------------------
awk '
/^[[:space:]]*srom_sysui[[:space:]]/ { pkg="com.android.systemui"; name=$2; res=$3; val=$4 }
/^[[:space:]]*srom_fw[[:space:]]/    { pkg="android";             name=$2; res=$3; val=$4 }
/^[[:space:]]*srom_(sysui|fw)[[:space:]]/ {
    key=pkg ":" res
    # Accept either literal 0xRRGGBB or variable references like "$SROM_P"
    if (val !~ /^0x[0-9A-Fa-f]+$/ && substr(val,1,1) != "$" && substr(val,1,2) != "\"$") { printf "BADCOLOUR %s %s\n", name, val; bad=1 }
    if (name in N && N[name] != key) { printf "NAME-CONFLICT %s: %s vs %s\n", name, N[name], key; bad=1 }
    if (key in K && K[key] != name) { printf "RES-CONFLICT %s: %s vs %s\n", key, K[key], name; bad=1 }
    N[name]=key; K[key]=name
    count++
}
END {
    printf "PACKED %d overlays\n", count
    if (bad) exit 1
}' lib/srom_lib.sh || fail "overlay pack conflict"

# Names must be namespaced and files must be regular files.
if grep -qE '^[[:space:]]*srom_(sysui|fw)[[:space:]]+[^[:space:]]+' lib/srom_lib.sh; then
    badnames=$(awk '/^[[:space:]]*srom_(sysui|fw)[[:space:]]/ && $2 !~ /^srom300_/ {print $2}' lib/srom_lib.sh)
    [ -z "$badnames" ] && pass "all overlay names use srom300_ prefix" || fail "unnamespaced overlays: $badnames"
fi

# --------------------------------------------------------------------------
section "Safety guardrails"
# --------------------------------------------------------------------------
DANGER='mount[[:space:]]+-o[[:space:]]+(rw|remount)|setenforce|magiskpolicy|resetprop|dd[[:space:]]+if=|mkfs|fastboot|rm[[:space:]]+-rf[[:space:]]+/(system|vendor|product)|>[[:space:]]*/system/'
hits=$(grep -rnE "$DANGER" lib modules/smoothrom-lxx521-v3-* modules/all-in-one-v240 2>/dev/null || true)
[ -z "$hits" ] && pass "no remount/security/system-write patterns" || { fail "dangerous pattern found:"; printf '%s\n' "$hits"; }

dirsh=$(find modules -type d -name '*.sh' 2>/dev/null || true)
[ -z "$dirsh" ] && pass "no directory named like a script" || { fail "directory-as-file artifact:"; printf '%s\n' "$dirsh"; }

# Systemless claim: modules must not contain a writable system app/framework payload.
if [ -d modules/all-in-one-v240/system/framework ] || [ -d modules/all-in-one-v240/system/app ]; then
    fail "ALL-IN-ONE contains system app/framework payload"
else
    pass "ALL-IN-ONE carries only media assets under system/"
fi

# --------------------------------------------------------------------------
section "Bundled assets"
# --------------------------------------------------------------------------
wp=$(find modules/smoothrom-lxx521-v3-visual/system/media/wallpapers -maxdepth 1 -name '*.jpg' 2>/dev/null | wc -l)
[ "$wp" -eq 6 ] && pass "6 wallpapers bundled" || fail "expected 6 wallpapers, found $wp"
snd=$(find modules/smoothrom-lxx521-v3-soundanim/assets/sounds -name '*.ogg' 2>/dev/null | wc -l)
[ "$snd" -eq 5 ] && pass "5 tones bundled" || fail "expected 5 tones, found $snd"
if unzip -t modules/smoothrom-lxx521-v3-soundanim/system/media/bootanimation.zip >/dev/null 2>&1; then
    pass "bootanimation.zip is a valid ZIP"
else
    fail "bootanimation.zip invalid"
fi
for f in assets/gestures.conf.sample; do
    [ -f "modules/smoothrom-lxx521-v3-gestures/$f" ] && pass "gestures: $f" || fail "gestures: $f missing"
done
[ -f modules/smoothrom-lxx521-v3-visual/install-fonts.sh ] && pass "font installer present" || fail "font installer missing"

# --------------------------------------------------------------------------
section "Gestures remain opt-in"
# --------------------------------------------------------------------------
if grep -q '^ENABLE=0' modules/smoothrom-lxx521-v3-gestures/assets/gestures.conf.sample; then
    pass "sample config is disabled by default"
else
    fail "sample gesture config is not disabled"
fi
if grep -q 'ENABLE=1' modules/all-in-one-v240/service.sh 2>/dev/null; then
    fail "ALL-IN-ONE applies gestures unconditionally"
else
    pass "ALL-IN-ONE gestures are config-gated"
fi

# --------------------------------------------------------------------------
section "Runtime simulation (mocked Android services)"
# --------------------------------------------------------------------------
if sh tests/simulate.sh; then
    pass "simulated overlay/settings lifecycle"
else
    fail "runtime simulation"
fi

section "End-to-end lifecycle (install / upgrade / uninstall / rollback)"
if sh tests/lifecycle.sh; then
    pass "lifecycle test"
else
    fail "lifecycle test"
fi

# --------------------------------------------------------------------------
printf '\n'
if [ "$FAILED" -eq 0 ]; then
    echo "All static checks passed."
    exit 0
fi
echo "$FAILED check(s) failed."
exit 1
