#!/bin/sh
# SmoothROM v3.0.0 built-artifact verification.
set -u
ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT" || exit 1

VERSION=$(cat VERSION 2>/dev/null || echo unknown)
VERSION_CODE=$(awk -F. '{printf "%d", ($1 * 1000) + ($2 * 100) + ($3 * 10)}' VERSION 2>/dev/null || echo 0)
EXPECTED=1
EXPECTED_ID=smoothrom300-allinone
FAILED=0
pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAILED=$((FAILED + 1)); }

TMP=$(mktemp -d "${TMPDIR:-/tmp}/srom-zips.XXXXXX") || exit 1
trap 'rm -rf "$TMP"' EXIT

ZIPS=$(ls -1 LXX521_SmoothROM_v${VERSION}_*_KSU.zip 2>/dev/null || true)
COUNT=$(printf '%s\n' "$ZIPS" | grep -c 'KSU.zip$' || true)
if [ "$COUNT" -eq "$EXPECTED" ]; then
    pass "$COUNT build artifact present"
else
    fail "expected $EXPECTED ZIP, found $COUNT (run 'make build')"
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
    for req in module.prop service.sh customize.sh uninstall.sh install-fonts.sh \
               srom_upgrade.sh ksu_adapter.sh magisk_adapter.sh system/bin/srom_lib.sh; do
        if printf '%s\n' "$entries" | grep -qx "$req"; then pass "$req"; else fail "$req missing"; fi
    done
    if printf '%s\n' "$entries" | grep -qE '^/|(^|/)\.\.(/|$)|(^|/)out/'; then
        fail "unsafe path entry"
    else
        pass "no absolute/traversal/out entries"
    fi
    if printf '%s\n' "$entries" | grep -qE '(^|/)\.git'; then fail ".git entry present"; else pass "no .git"; fi

    prop=$(unzip -p "$zip" module.prop 2>/dev/null || true)
    ver=$(printf '%s\n' "$prop" | sed -n 's/^version=//p' | head -n1)
    vc=$(printf '%s\n' "$prop" | sed -n 's/^versionCode=//p' | head -n1)
    id=$(printf '%s\n' "$prop" | sed -n 's/^id=//p' | head -n1)
    name=$(printf '%s\n' "$prop" | sed -n 's/^name=//p' | head -n1)
    desc=$(printf '%s\n' "$prop" | sed -n 's/^description=//p' | head -n1)
    support=$(printf '%s\n' "$prop" | sed -n 's/^support=//p' | head -n1)
    release=$(printf '%s\n' "$prop" | sed -n 's/^release=//p' | head -n1)

    [ "$ver" = "v$VERSION" ] && pass "module.prop version" || fail "module.prop version '$ver'"
    [ "$vc" = "$VERSION_CODE" ] && pass "module.prop versionCode" || fail "module.prop versionCode '$vc'"
    [ "$id" = "$EXPECTED_ID" ] && pass "module.prop id" || fail "module.prop id '$id' != $EXPECTED_ID"
    case "$name" in *"v$VERSION"*) pass "module.prop name identifies v$VERSION" ;; *) fail "module.prop name '$name'" ;; esac
    case "$desc" in *"v$VERSION"*) pass "module.prop description identifies v$VERSION" ;; *) fail "module.prop description not versioned" ;; esac
    case "$support" in *"/v$VERSION"*) pass "module.prop support URL" ;; *) fail "module.prop support URL '$support'" ;; esac
    case "$release" in *"/v$VERSION"*) pass "module.prop release URL" ;; *) fail "module.prop release URL '$release'" ;; esac

    for f in service.sh customize.sh uninstall.sh install-fonts.sh system/bin/srom_lib.sh; do
        perms=$(unzip -Z "$zip" "$f" 2>/dev/null | awk '{print $1}' | head -n1)
        case "$perms" in
            *x*) pass "$f executable" ;;
            *) fail "$f not executable ($perms)" ;;
        esac
    done

    embedded_lib=$(unzip -p "$zip" system/bin/srom_lib.sh 2>/dev/null | sha256sum | cut -d' ' -f1)
    source_lib=$(sha256sum lib/srom_lib.sh | cut -d' ' -f1)
    [ "$embedded_lib" = "$source_lib" ] && pass "embedded srom_lib.sh matches source" \
        || fail "embedded srom_lib.sh differs from source"

    mode_bad=$(python3 - "$zip" <<'PY'
import stat
import sys
import zipfile

scripts = {
    "customize.sh",
    "install-fonts.sh",
    "service.sh",
    "system/bin/srom_lib.sh",
    "uninstall.sh",
}
bad = []
with zipfile.ZipFile(sys.argv[1]) as archive:
    names = archive.namelist()
    if names != sorted(names):
        bad.append("entry-order")
    if len(names) != len(set(names)):
        bad.append("duplicate-entry")
    for info in archive.infolist():
        mode = info.external_attr >> 16
        if info.is_dir():
            if not stat.S_ISDIR(mode) or stat.S_IMODE(mode) != 0o755:
                bad.append(f"{info.filename}:dir-mode")
        elif info.filename in scripts:
            if not stat.S_ISREG(mode) or stat.S_IMODE(mode) != 0o755:
                bad.append(f"{info.filename}:script-mode")
        elif not stat.S_ISREG(mode) or stat.S_IMODE(mode) != 0o644:
            bad.append(f"{info.filename}:file-mode")
print(" ".join(bad))
PY
)
    [ -z "$mode_bad" ] && pass "deterministic order and normalized modes" \
        || fail "ZIP mode/order problems: $mode_bad"

    wp=$(printf '%s\n' "$entries" | grep -c '^system/media/wallpapers/.*\.jpg$' || true)
    snd=$(printf '%s\n' "$entries" | grep -c '^assets/sounds/.*\.ogg$' || true)
    [ "$wp" -eq 6 ] && pass "ALL-IN-ONE: 6 wallpapers" || fail "ALL-IN-ONE: $wp wallpapers"
    [ "$snd" -eq 5 ] && pass "ALL-IN-ONE: 5 tones" || fail "ALL-IN-ONE: $snd tones"
    printf '%s\n' "$entries" | grep -qx 'system/media/bootanimation.zip' \
        && pass "ALL-IN-ONE: boot animation" || fail "ALL-IN-ONE: boot animation missing"
    printf '%s\n' "$entries" | grep -qx 'assets/gestures.conf.sample' \
        && pass "ALL-IN-ONE: gesture sample" || fail "ALL-IN-ONE: gesture sample missing"
    printf '%s\n' "$entries" | grep -qx 'install-fonts.sh' \
        && pass "ALL-IN-ONE: font installer" || fail "ALL-IN-ONE: font installer missing"

    if unzip -p "$zip" system/media/bootanimation.zip > "$TMP/bootanimation.zip" 2>/dev/null \
       && unzip -t "$TMP/bootanimation.zip" >/dev/null 2>&1; then
        pass "nested bootanimation.zip integrity"
    else
        fail "nested bootanimation.zip invalid"
    fi

    if printf '%s\n' "$entries" | grep -qiE '(^|/)(.*\.keystore|.*\.jks|.*\.p12|.*\.pfx)$'; then
        fail "keystore entry present in ZIP"
    else
        pass "no keystore entry in ZIP"
    fi
    if unzip -p "$zip" 2>/dev/null | grep -aE -q 'BEGIN (RSA |EC |OPENSSH |)PRIVATE KEY|RELEASE_STORE_PASSWORD|RELEASE_KEY_PASSWORD|storePassword|keyPassword'; then
        fail "credential marker present in ZIP"
    else
        pass "no credential markers in ZIP"
    fi
done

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
    [ "$sums" -eq "$EXPECTED" ] && pass "SHA256SUMS.txt covers $EXPECTED ZIP" \
        || fail "SHA256SUMS.txt covers $sums/$EXPECTED ZIP"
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
