#!/bin/sh
# SmoothROM v2.4.0 built-artifact verification.
set -u
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT" || exit 1

VERSION=$(cat VERSION 2>/dev/null || echo unknown)
VERSION_CODE=$(printf '%s' "$VERSION" | tr -d '.'; printf '0')
FAILED=0
pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAILED=$((FAILED + 1)); }

EXPECTED=9
ZIPS=$(ls -1 LXX521_SmoothROM_v${VERSION}_*_KSU.zip 2>/dev/null || true)
COUNT=$(printf '%s\n' "$ZIPS" | grep -c 'KSU.zip$' || true)
if [ "$COUNT" -eq "$EXPECTED" ]; then
    pass "$COUNT build artifacts present"
else
    fail "expected $EXPECTED ZIPs, found $COUNT (run 'make build')"
fi

for zip in $ZIPS; do
    echo "-- $zip"
    if zip -T "$zip" >/dev/null 2>&1; then pass "ZIP integrity"; else fail "$zip corrupt"; continue; fi
    if [ -f "$zip.sha256" ] && sha256sum -c "$zip.sha256" >/dev/null 2>&1; then
        pass "SHA-256 matches sidecar"
    else
        fail "$zip checksum missing/mismatch"
    fi

    entries=$(unzip -Z1 "$zip" 2>/dev/null || true)
    for req in module.prop service.sh customize.sh uninstall.sh system/bin/srom_lib.sh; do
        if printf '%s\n' "$entries" | grep -qx "$req"; then pass "$req"; else fail "$req missing"; fi
    done
    if printf '%s\n' "$entries" | grep -qE '^/|(^|/)\.\.(/|$)|(^|/)out/'; then
        fail "unsafe path entry"
    else
        pass "no absolute/traversal/out entries"
    fi
    if printf '%s\n' "$entries" | grep -qE '(^|/)\.git'; then fail ".git entry present"; else pass "no .git"; fi

    ver=$(unzip -p "$zip" module.prop 2>/dev/null | sed -n 's/^version=//p' | head -n1)
    vc=$(unzip -p "$zip" module.prop 2>/dev/null | sed -n 's/^versionCode=//p' | head -n1)
    [ "$ver" = "v$VERSION" ] && pass "module.prop version" || fail "module.prop version '$ver'"
    [ "$vc" = "$VERSION_CODE" ] && pass "module.prop versionCode" || fail "module.prop versionCode '$vc'"

    # Scripts must be executable inside the ZIP.
    perms=$(unzip -Z "$zip" service.sh 2>/dev/null | awk '{print $1}' | head -n1)
    case "$perms" in
        -rwx*|*x*) pass "service.sh executable" ;;
        *) fail "service.sh not executable ($perms)" ;;
    esac
done

# --------------------------------------------------------------------------
# ALL-IN-ONE content expectations
# --------------------------------------------------------------------------
AIO="LXX521_SmoothROM_v${VERSION}_ALL_IN_ONE_KSU.zip"
if [ -f "$AIO" ]; then
    e=$(unzip -Z1 "$AIO")
    wp=$(printf '%s\n' "$e" | grep -c '^system/media/wallpapers/.*\.jpg$' || true)
    snd=$(printf '%s\n' "$e" | grep -c '^assets/sounds/.*\.ogg$' || true)
    [ "$wp" -eq 6 ] && pass "ALL-IN-ONE: 6 wallpapers" || fail "ALL-IN-ONE: $wp wallpapers"
    [ "$snd" -eq 5 ] && pass "ALL-IN-ONE: 5 tones" || fail "ALL-IN-ONE: $snd tones"
    printf '%s\n' "$e" | grep -qx 'system/media/bootanimation.zip' \
        && pass "ALL-IN-ONE: boot animation" || fail "ALL-IN-ONE: boot animation missing"
    printf '%s\n' "$e" | grep -qx 'assets/gestures.conf.sample' \
        && pass "ALL-IN-ONE: gesture sample" || fail "ALL-IN-ONE: gesture sample missing"
    printf '%s\n' "$e" | grep -qx 'install-fonts.sh' \
        && pass "ALL-IN-ONE: font installer" || fail "ALL-IN-ONE: font installer missing"
fi

# --------------------------------------------------------------------------
# SHA256SUMS.txt coverage
# --------------------------------------------------------------------------
if [ -f SHA256SUMS.txt ]; then
    if sha256sum -c SHA256SUMS.txt >/dev/null 2>&1; then
        pass "SHA256SUMS.txt verifies"
    else
        fail "SHA256SUMS.txt mismatch"
    fi
    sums=$(grep -c 'KSU.zip$' SHA256SUMS.txt || true)
    [ "$sums" -eq "$EXPECTED" ] && pass "SHA256SUMS.txt covers $EXPECTED ZIPs" \
        || fail "SHA256SUMS.txt covers $sums/$EXPECTED ZIPs"
else
    fail "SHA256SUMS.txt missing (run 'make sums')"
fi

printf '\n'
if [ "$FAILED" -eq 0 ]; then
    echo "All artifact checks passed."
    exit 0
fi
echo "$FAILED artifact check(s) failed."
exit 1
