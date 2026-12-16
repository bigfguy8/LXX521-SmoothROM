#!/system/bin/sh
# SmoothROM Phase 2 RRO installer
# Verifies APK integrity and SDK compatibility before installation

set -u

MODDIR=${0%/*}
APK_PATH="$MODDIR/system/product/overlay/SmoothROM_Phase2_RRO/phase2-rro.apk"
EXPECTED_SHA256="2be11bcfb6dcae959e2f250467fc97c6ade090b7170454a8e27ebb99a38b9b29"

ui_print() { printf '%s\n' "$1"; }

ui_print "- SmoothROM Phase 2 RRO Installer"
ui_print "- Verifying SDK compatibility..."

SDK=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)
case "$SDK" in ''|*[!0-9]*) SDK=0 ;; esac

if [ "$SDK" -lt 35 ]; then
    ui_print "! Android 15 (SDK 35) required; this device reports SDK $SDK"
    exit 1
fi

ui_print "- SDK $SDK OK (Android 15+)"

# Verify APK exists
if [ ! -f "$APK_PATH" ]; then
    ui_print "! APK not found at $APK_PATH"
    exit 1
fi

# Verify APK integrity (SHA-256) - requires apksigner or sha256sum
if command -v sha256sum >/dev/null 2>&1; then
    ACTUAL_SHA256=$(sha256sum "$APK_PATH" | cut -d' ' -f1)
    if [ "$ACTUAL_SHA256" != "$EXPECTED_SHA256" ]; then
        ui_print "! APK SHA-256 mismatch!"
        ui_print "  Expected: $EXPECTED_SHA256"
        ui_print "  Actual:   $ACTUAL_SHA256"
        exit 1
    fi
    ui_print "- APK SHA-256 verified"
elif command -v apksigner >/dev/null 2>&1; then
    if ! apksigner verify --verbose "$APK_PATH" >/dev/null 2>&1; then
        ui_print "! APK signature verification failed"
        exit 1
    fi
    ui_print "- APK signature verified"
else
    ui_print "! Neither sha256sum nor apksigner available for verification"
    exit 1
fi

# Verify APK structure with aapt2 if available
if command -v aapt2 >/dev/null 2>&1; then
    if ! aapt2 dump xmltree "$APK_PATH" --file AndroidManifest.xml >/dev/null 2>&1; then
        ui_print "! APK manifest invalid"
        exit 1
    fi
    ui_print "- APK manifest structure OK"
fi

ui_print "- All verification gates passed"
ui_print "- Phase 2 RRO will be active on next reboot"
