#!/system/bin/sh
# KernelSU/Magisk installer hook for SmoothROM — ALL-IN-ONE
# Automatic root-platform detection and adapter selection.
ui_print() { printf '%s\n' "$1"; }
srom_log() { ui_print "[srom] $1"; }
[ -n "${MODPATH:-}" ] || { echo "MODPATH is not set - run from KernelSU"; exit 1; }
MODULES_DIR=${SMOOTHROM_MODULES_DIR:-/data/adb/modules}
MODULE_VERSION=$(sed -n 's/^version=//p' "$MODPATH/module.prop" 2>/dev/null | head -n 1 | tr -d '\r')
[ -n "$MODULE_VERSION" ] || MODULE_VERSION="v3.x"

# ── Root-platform detection ───────────────────────────────────────────
# Detect the active root manager and set SROM_ROOT_PLATFORM.
# Supported values: kernelsu_next, kernelsu, magisk, none
# The detection verifies actual platform capabilities before selecting an adapter.
# Default (none/kernelsu) behavior is identical to unadorned v3.0.1 install.
# Only platform-specific code paths branch off the default.

srom_detect_root_platform() {
    # adb_dir is /data/adb on real installs under both manager families.
    # The env override exists so offline tests can point detection at
    # fixtures instead of real system paths.
    adb_dir="${SROM_ADB_DIR:-/data/adb}"

    # KernelSU family: the ksud daemon lives at <adb>/ksud on both
    # standard KernelSU and KernelSU Next. $MODPATH/../../ksud covers
    # the modules/<id> and modules_update/<id> layouts (Phase 8).
    ksud_found=0
    [ -x "$adb_dir/ksud" ] 2>/dev/null && ksud_found=1
    [ -x "$MODPATH/../../ksud" ] 2>/dev/null && ksud_found=1

    # KernelSU Next: ksud plus its logcat marker under ksu/log/.
    if [ "$ksud_found" = "1" ]; then
        if [ -f "$adb_dir/ksu/log/logcat.log" ] 2>/dev/null || [ -f "$MODPATH/../../ksu/log/logcat.log" ] 2>/dev/null; then
            SROM_ROOT_PLATFORM="kernelsu_next"
            srom_log "detected KernelSU Next platform"
            return 0
        fi
        # ksud without the Next marker: standard KernelSU.
        SROM_ROOT_PLATFORM="kernelsu"
        srom_log "detected KernelSU platform"
        return 0
    fi

    # Standard KernelSU fallback signal: ksu/ksu executable
    # (legacy layouts without a top-level ksud).
    if [ -x "$adb_dir/ksu/ksu" ] 2>/dev/null || [ -x "$MODPATH/../../ksu/ksu" ] 2>/dev/null; then
        SROM_ROOT_PLATFORM="kernelsu"
        srom_log "detected KernelSU platform"
        return 0
    fi

    # Magisk: /magisk mount or /sbin/.magisk marker (directory or file),
    # the installer's $MAGISKTMP environment, or the magisk binary under
    # <adb>/magisk/. Checked after the KernelSU family so stale Magisk files
    # left by a previous install cannot misclassify a KernelSU device.
    if [ -d "/magisk" ] 2>/dev/null || [ -d "/sbin/.magisk" ] 2>/dev/null || [ -f "/sbin/.magisk" ] 2>/dev/null || [ -n "${MAGISKTMP:-}" ] || [ -x "$adb_dir/magisk/magisk" ] 2>/dev/null; then
        SROM_ROOT_PLATFORM="magisk"
        srom_log "detected Magisk platform"
        return 0
    fi

    # No root manager detected
    # shellcheck disable=SC2034
    SROM_ROOT_PLATFORM="none"
    srom_log "no root manager detected — systemless install"
    return 0
}

# Run detection early in install
srom_detect_root_platform
STATE_DIR=${SROM_STATE_DIR:-/data/adb/smoothrom}
API=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)
case "$API" in ''|*[!0-9]*) API=0 ;; esac
if [ "$API" -lt 35 ]; then
  ui_print "! Android 15 (SDK 35) required; this device reports SDK $API"
  exit 1
fi
[ "$API" -ge 36 ] && ui_print "! SDK $API is best-effort and untested; Android 15 (SDK 35) is primary"
ui_print "- SmoothROM $MODULE_VERSION ALL-IN-ONE"
ui_print "- Systemless: no firmware partitions are modified"
chmod 0755 "$MODPATH/service.sh" "$MODPATH/uninstall.sh" "$MODPATH/customize.sh" 2>/dev/null || true
chmod 0755 "$MODPATH/system/bin/srom_lib.sh" 2>/dev/null || true
chmod 0755 "$MODPATH/install-fonts.sh" 2>/dev/null || true

# Remove known-broken legacy modules
for legacy in \
    smoothrom_v230_systemui \
    smoothrom_v231_systemui \
    smoothrom-glass-bundle \
    ios-glass-overlay \
    systemui-liquid-glass \
    smoothrom240-allinone \
    smoothrom240-systemui \
    smoothrom240-lockscreen \
    smoothrom240-statusbar \
    smoothrom240-controlcenter \
    smoothrom240-battery \
    smoothrom240-visual \
    smoothrom240-soundanim \
    smoothrom240-gestures \
    smoothrom250-allinone \
    smoothrom250-systemui \
    smoothrom250-lockscreen \
    smoothrom250-statusbar \
    smoothrom250-controlcenter \
    smoothrom250-battery \
    smoothrom250-visual \
    smoothrom250-soundanim \
    smoothrom250-gestures \
    smoothrom280-allinone \
    smoothrom290-allinone; do
    if [ -d "$MODULES_DIR/$legacy" ]; then
        touch "$MODULES_DIR/$legacy/remove"
        ui_print "- Scheduled removal of superseded module: $legacy"
    fi
done
if [ -d "$MODULES_DIR/smoothrom-lxx521" ]; then
    ui_print "! Legacy smoothrom-lxx521 found."
    ui_print "! v3 disables its overlay names at boot. Uninstall it if not needed."
fi

# ── Upgrade detection: is this an upgrade from an existing installation? ──
# Existing state, backups, or an installed v3 module means user settings and
# shared-storage media must be preserved. Detect before seeding fresh state.
export IS_UPGRADE=0
if [ -f "$STATE_DIR/gestures.conf" ] || [ -d "$STATE_DIR/backup" ] \
        || [ -f "$MODULES_DIR/smoothrom300-allinone/module.prop" ]; then
    IS_UPGRADE=1
    srom_log "detected upgrade from existing installation"
fi

mkdir -p "$STATE_DIR" 2>/dev/null || true
if [ ! -f "$STATE_DIR"/gestures.conf ] && [ -f "$MODPATH/assets/gestures.conf.sample" ]; then
    cp "$MODPATH/assets/gestures.conf.sample" "$STATE_DIR/gestures.conf" 2>/dev/null || true
fi
ui_print "- Gestures are INACTIVE (enable in $STATE_DIR/gestures.conf)"

# One module, eight styles, runtime colour tints only
ui_print "- Liquid Glass Pro: up to 103 colour tints, 8 styles, 6 wallpapers, 5 tones, boot anim"
ui_print "- Installation complete. Reboot to apply."

# ── Platform-specific adapter delegation ─────────────────────────────────
# Only runs when the corresponding platform is detected.

# ── KernelSU Next adapter ──────────────────────────────────────────────
# Platform-specific installation logic for KernelSU Next.
# Only runs when SROM_ROOT_PLATFORM is explicitly kernelsu_next.
# Delegates to the dedicated ksu_adapter.sh module for interface verification.
# Preserves all user settings, themes, overlays and rollback safety.

if [ "$SROM_ROOT_PLATFORM" = "kernelsu_next" ]; then
    . "$MODPATH/ksu_adapter.sh"
fi

# ── Magisk adapter ──────────────────────────────────────────────────────
# Platform-specific installation logic for Magisk.
# Only runs when SROM_ROOT_PLATFORM is explicitly magisk.
# Delegates to the dedicated magisk_adapter.sh module for interface verification.
# Preserves all user settings, themes, overlays and rollback safety.

if [ "$SROM_ROOT_PLATFORM" = "magisk" ]; then
    . "$MODPATH/magisk_adapter.sh"
fi

# ── Standard KernelSU (non-Next) adapter ────────────────────────────────
# When SROM_ROOT_PLATFORM is "kernelsu" (not "kernelsu_next"),
# the standard srom_lib.sh initialization handles installation without a dedicated adapter.

if [ "$SROM_ROOT_PLATFORM" = "kernelsu" ]; then
    . "$MODPATH/system/bin/srom_lib.sh" 2>/dev/null || true
fi

# ── No-root/systemless path ────────────────────────────────────────────
# When SROM_ROOT_PLATFORM is "none", the default systemless behavior applies.

if [ "$SROM_ROOT_PLATFORM" = "none" ]; then
    . "$MODPATH/system/bin/srom_lib.sh" 2>/dev/null || true
fi
