#!/bin/sh
# SmoothROM v3.0.0 static validation suite. Exits non-zero on any failure.
set -u
ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT" || exit 1

FAILED=0
pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAILED=$((FAILED + 1)); }
section() { printf '\n== %s ==\n' "$1"; }

MODULE=all-in-one-v300
MODDIR="modules/$MODULE"
EXPECTED_ID=smoothrom300-allinone
EXPECTED_VERSION=3.0.0
EXPECTED_CODE=3000

# --------------------------------------------------------------------------
section "Version and release metadata"
# --------------------------------------------------------------------------
if [ "$(cat VERSION 2>/dev/null)" = "$EXPECTED_VERSION" ]; then
    pass "VERSION=$EXPECTED_VERSION"
else
    fail "VERSION is not $EXPECTED_VERSION"
fi

for req in module.prop service.sh customize.sh uninstall.sh install-fonts.sh; do
    if [ -f "$MODDIR/$req" ]; then pass "$MODULE/$req"; else fail "$MODULE/$req missing"; fi
done
if [ ! -f "$MODDIR/module.prop" ]; then
    printf '\nRelease metadata missing.\n'
    exit 1
fi

id=$(sed -n 's/^id=//p' "$MODDIR/module.prop" | head -n1)
name=$(sed -n 's/^name=//p' "$MODDIR/module.prop" | head -n1)
ver=$(sed -n 's/^version=//p' "$MODDIR/module.prop" | head -n1)
vc=$(sed -n 's/^versionCode=//p' "$MODDIR/module.prop" | head -n1)
desc=$(sed -n 's/^description=//p' "$MODDIR/module.prop" | head -n1)
support=$(sed -n 's/^support=//p' "$MODDIR/module.prop" | head -n1)
release=$(sed -n 's/^release=//p' "$MODDIR/module.prop" | head -n1)

case "$id" in
    "$EXPECTED_ID") pass "module id=$EXPECTED_ID" ;;
    *) fail "module id '$id' != $EXPECTED_ID" ;;
esac
case "$name" in
    *"v$EXPECTED_VERSION"*) pass "module name identifies v$EXPECTED_VERSION" ;;
    *) fail "module name does not identify v$EXPECTED_VERSION: '$name'" ;;
esac
[ "$ver" = "v$EXPECTED_VERSION" ] && pass "version=v$EXPECTED_VERSION" \
    || fail "version '$ver' != v$EXPECTED_VERSION"
[ "$vc" = "$EXPECTED_CODE" ] && pass "versionCode=$EXPECTED_CODE" \
    || fail "versionCode '$vc' != $EXPECTED_CODE"
case "$vc" in
    ''|*[!0-9]*) fail "versionCode is not numeric" ;;
    *) pass "versionCode is numeric" ;;
esac
case "$desc" in
    *"v$EXPECTED_VERSION"*) pass "description identifies v$EXPECTED_VERSION" ;;
    *) fail "description does not identify v$EXPECTED_VERSION" ;;
esac
case "$support" in
    *"/v$EXPECTED_VERSION"*) pass "support URL identifies v$EXPECTED_VERSION" ;;
    *) fail "support URL is not versioned: '$support'" ;;
esac
case "$release" in
    *"/v$EXPECTED_VERSION"*) pass "release URL identifies v$EXPECTED_VERSION" ;;
    *) fail "release URL is not versioned: '$release'" ;;
esac

dups=$(sed -n 's/^\([A-Za-z][A-Za-z0-9]*\)=.*/\1/p' "$MODDIR/module.prop" | sort | uniq -d)
[ -z "$dups" ] && pass "module.prop has no duplicate keys" || fail "duplicate module.prop keys: $dups"
if grep -nE '^[A-Za-z][A-Za-z0-9]*[[:space:]]+=' "$MODDIR/module.prop" >/dev/null 2>&1; then
    fail "module.prop has whitespace before '='"
else
    pass "module.prop key formatting"
fi
if grep -q "$(printf '\r')" "$MODDIR/module.prop" 2>/dev/null; then
    fail "module.prop contains CRLF line endings"
else
    pass "module.prop uses LF line endings"
fi

# --------------------------------------------------------------------------
section "Shell syntax"
# --------------------------------------------------------------------------
for f in lib/srom_lib.sh tests/*.sh; do
    if sh -n "$f" 2>/dev/null; then pass "$f"; else fail "$f (syntax)"; fi
done
for f in $(find modules -type f -name '*.sh' | sort); do
    if sh -n "$f" 2>/dev/null; then pass "$f"; else fail "$f (syntax)"; fi
done

# --------------------------------------------------------------------------
section "Migration and compatibility"
# --------------------------------------------------------------------------
for legacy in smoothrom240-allinone smoothrom250-allinone; do
    if grep -q "$legacy" "$MODDIR/customize.sh"; then
        pass "legacy $legacy scheduled for removal"
    else
        fail "legacy $legacy not scheduled for removal"
    fi
done
if sed -n '/for legacy in/,/; do/p' "$MODDIR/customize.sh" | grep -q "$EXPECTED_ID"; then
    fail "new module id $EXPECTED_ID appears in legacy removal list"
else
    pass "new module id is not self-removed"
fi
for prefix in srom240_ srom250_ srom270_; do
    if grep -q "$prefix" lib/srom_lib.sh; then
        pass "library cleans old prefix $prefix"
    else
        fail "library does not clean old prefix $prefix"
    fi
done
if grep -q 'srom300_' "$MODDIR/uninstall.sh"; then
    pass "uninstall hook targets srom300_ overlays"
else
    fail "uninstall hook does not target srom300_ overlays"
fi
# Every overlay the library can create must fall under a prefix the uninstall
# hook disables, otherwise removal leaves live overlays behind.
uninstall_prefixes=$(sed -n '/for _p in/,/; do/p' "$MODDIR/uninstall.sh" \
    | grep -oE 'srom300_[a-z]+' | sort -u)
uncovered=""
for name in $(awk '/^[[:space:]]*srom_(sysui|fw)(_int)?[[:space:]]/ {print $2}' \
        lib/srom_lib.sh | sort -u); do
    covered=0
    for p in $uninstall_prefixes; do
        case "$name" in "$p"*) covered=1; break ;; esac
    done
    [ "$covered" -eq 1 ] || uncovered="$uncovered $name"
done
[ -z "$uncovered" ] && pass "uninstall hook covers every overlay prefix" \
    || fail "uninstall leaves overlays behind:$uncovered"

# --------------------------------------------------------------------------
section "Shared library contract"
# --------------------------------------------------------------------------
for fn in srom_log srom_detect_sdk srom_wait_boot srom_lock srom_unlock srom_init \
          srom_lookup_probe srom_resource_exists srom_enable srom_cleanup srom_is_good \
          srom_overlay_cache_init \
          srom_fabricate srom_sysui srom_fw srom_fabricate_int srom_sysui_int srom_fw_int \
          srom_style_load srom_palette_values srom_fix_dynamic_palette \
          srom_cleanup_legacy srom_disable_prefix srom_prefix srom_restart_sysui \
          srom_finish srom_setting_file srom_setting_backup srom_setting_apply \
          srom_setting_restore_all srom_sync_dir srom_scan_media srom_gesture_config \
          srom_module_installed srom_pack_disabled srom_pack_prepare \
          srom_pack_palette srom_pack_systemui srom_pack_dynamic_island \
          srom_pack_floating_panels srom_pack_lockscreen srom_pack_controlcenter \
          srom_pack_statusbar srom_pack_live_activities srom_pack_charging \
          srom_pack_edge_lighting srom_pack_volume srom_pack_power srom_pack_battery \
          srom_pack_brightness srom_pack_navbar srom_pack_dialogs srom_pack_dimensions \
          srom_pack_all; do
    if grep -q "^$fn()" lib/srom_lib.sh; then pass "lib: $fn"; else fail "lib: $fn missing"; fi
done

callers=$(cat "$MODDIR"/service.sh "$MODDIR"/uninstall.sh 2>/dev/null || true)
for fn in $(printf '%s\n' "$callers" | grep -oE 'srom_pack_[a-z]+|srom_gesture_config|srom_sync_dir|srom_setting_restore_all' | sort -u); do
    if grep -q "^$fn()" lib/srom_lib.sh; then
        pass "$MODULE -> $fn"
    else
        fail "$MODULE calls undefined $fn"
    fi
done

# --------------------------------------------------------------------------
section "Dynamic palette disable-list parity"
# --------------------------------------------------------------------------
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
/^[[:space:]]*srom_sysui(_int)?[[:space:]]/ { pkg="com.android.systemui"; name=$2; res=$3; val=$4 }
/^[[:space:]]*srom_fw(_int)?[[:space:]]/    { pkg="android";             name=$2; res=$3; val=$4 }
/^[[:space:]]*srom_(sysui|fw)(_int)?[[:space:]]/ {
    key=pkg ":" res
    # Colour literals, SROM palette references, or integer dimensions.
    if (val !~ /^0x[0-9A-Fa-f]+$/ && val !~ /^\$SROM_[A-Z0-9_]+$/ \
        && val !~ /^"\$SROM_[A-Z0-9_]+"$/ && val !~ /^[0-9]+$/) {
        printf "BADVALUE %s %s\n", name, val; bad=1
    }
    if (name in N) { printf "DUP-NAME %s\n", name; bad=1 }
    if (key in V && V[key] != val) {
        printf "RES-CONFLICT %s: %s=%s vs %s=%s\n", key, K[key], V[key], name, val; bad=1
    }
    N[name]=key
    if (!(key in V)) { V[key]=val; K[key]=name }
    count++
}
END {
    printf "PACKED %d overlays\n", count
    if (bad) exit 1
}' lib/srom_lib.sh || fail "overlay pack conflict"

if grep -qE '^[[:space:]]*srom_(sysui|fw)(_int)?[[:space:]]+[^[:space:]]+' lib/srom_lib.sh; then
    badnames=$(awk '/^[[:space:]]*srom_(sysui|fw)(_int)?[[:space:]]/ && $2 !~ /^srom300_/ {print $2}' lib/srom_lib.sh)
    [ -z "$badnames" ] && pass "all overlay names use srom300_ prefix" || fail "unnamespaced overlays: $badnames"
fi

dups=$(sed -n '/^srom_pack_all()/,/^}/p' lib/srom_lib.sh | grep -oE 'srom_pack_[a-z_]+' | sort | uniq -d)
[ -z "$dups" ] && pass "srom_pack_all has no duplicate pack calls" || fail "duplicate pack calls: $dups"

# --------------------------------------------------------------------------
section "Palette completeness (all styles)"
# --------------------------------------------------------------------------
palette_vars=$(grep -E '^[[:space:]]*srom_(sysui|fw)(_int)?[[:space:]]' lib/srom_lib.sh \
    | grep -oE '\$SROM_[A-Z0-9_]+' | tr -d '$' | sort -u)
for style in ios crystal frosted neon aqua minimal aurora sunrise; do
    missing=$(
        SROM_STYLE=$style
        export SROM_STYLE
        . ./lib/srom_lib.sh
        srom_palette_values "$style"
        for v in $palette_vars; do
            eval "val=\${$v}"
            [ -n "$val" ] || printf '%s ' "$v"
        done
    )
    [ -z "$missing" ] && pass "palette '$style' defines every referenced colour" \
        || fail "palette '$style' missing: $missing"
done

# --------------------------------------------------------------------------
section "Safety guardrails"
# --------------------------------------------------------------------------
DANGER='mount[[:space:]]+-o[[:space:]]+(rw|remount)|setenforce|magiskpolicy|resetprop|dd[[:space:]]+if=|mkfs|fastboot|rm[[:space:]]+-rf[[:space:]]+/(system|vendor|product)|>[[:space:]]*/system/'
hits=$(grep -rnE "$DANGER" lib "$MODDIR" 2>/dev/null || true)
[ -z "$hits" ] && pass "no remount/security/system-write patterns" || { fail "dangerous pattern found:"; printf '%s\n' "$hits"; }

dirsh=$(find modules -type d -name '*.sh' 2>/dev/null || true)
[ -z "$dirsh" ] && pass "no directory named like a script" || { fail "directory-as-file artifact:"; printf '%s\n' "$dirsh"; }

if [ -d "$MODDIR/system/framework" ] || [ -d "$MODDIR/system/app" ]; then
    fail "ALL-IN-ONE contains system app/framework payload"
else
    pass "ALL-IN-ONE carries only media assets under system/"
fi

secret_files=$(find . -path ./.git -prune -o -type f \( -name '*.keystore' -o -name '*.jks' -o -name '*.p12' -o -name '*.pfx' \) -print 2>/dev/null || true)
[ -z "$secret_files" ] && pass "no keystore files in tree" || { fail "keystore file present:"; printf '%s\n' "$secret_files"; }

secret_hits=$(grep -rIlE 'BEGIN (RSA |EC |OPENSSH |)PRIVATE KEY|RELEASE_STORE_PASSWORD|RELEASE_KEY_PASSWORD|storePassword|keyPassword' lib "$MODDIR" 2>/dev/null || true)
[ -z "$secret_hits" ] && pass "no credential markers in release sources" || { fail "credential marker found:"; printf '%s\n' "$secret_hits"; }

b64_hits=$(grep -rInE '^[A-Za-z0-9+/=]{500,}$' lib "$MODDIR" tests 2>/dev/null || true)
[ -z "$b64_hits" ] && pass "no embedded long base64 blobs" || { fail "long base64 blob found:"; printf '%s\n' "$b64_hits"; }

# --------------------------------------------------------------------------
section "Bundled assets"
# --------------------------------------------------------------------------
wp=$(find "$MODDIR/system/media/wallpapers" -maxdepth 1 -name '*.jpg' 2>/dev/null | wc -l | tr -d ' ')
[ "$wp" -eq 6 ] && pass "6 wallpapers bundled" || fail "expected 6 wallpapers, found $wp"
snd=$(find "$MODDIR/assets/sounds" -name '*.ogg' 2>/dev/null | wc -l | tr -d ' ')
[ "$snd" -eq 5 ] && pass "5 tones bundled" || fail "expected 5 tones, found $snd"
if unzip -t "$MODDIR/system/media/bootanimation.zip" >/dev/null 2>&1; then
    pass "bootanimation.zip is a valid ZIP"
else
    fail "bootanimation.zip invalid or missing"
fi
[ -f "$MODDIR/assets/gestures.conf.sample" ] && pass "gestures: sample config" || fail "gestures: sample config missing"
[ -f "$MODDIR/install-fonts.sh" ] && pass "font installer present" || fail "font installer missing"
[ -d "$MODDIR/assets/fonts" ] && pass "font assets present" || fail "font assets missing"
[ -d "$MODDIR/assets/icons" ] && pass "icon assets present" || fail "icon assets missing"

# --------------------------------------------------------------------------
section "Gestures remain opt-in"
# --------------------------------------------------------------------------
if grep -q '^ENABLE=0' "$MODDIR/assets/gestures.conf.sample"; then
    pass "sample config is disabled by default"
else
    fail "sample gesture config is not disabled"
fi
if grep -q 'ENABLE=1' "$MODDIR/service.sh" 2>/dev/null; then
    fail "ALL-IN-ONE applies gestures unconditionally"
else
    pass "ALL-IN-ONE gestures are config-gated"
fi
if grep -q 'srom_gesture_config' "$MODDIR/service.sh" 2>/dev/null; then
    pass "service invokes gesture config loader"
else
    fail "service does not invoke gesture config loader"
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
    echo "All checks passed."
    exit 0
fi
echo "$FAILED check(s) failed."
exit 1
