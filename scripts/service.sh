#!/system/bin/sh
# SmoothROM KernelSU Module Service
# Runs all tuning/debloat/monitoring scripts directly from the module path.
# No dependency on /system/bin magic-mount (works even if module mount is off).
# shellcheck shell=sh disable=SC3043,SC2009
set -eu

MODDIR=${0%/*}
MODPATH=$MODDIR
BIN="$MODPATH/system/bin"

# SDK detection is shared with all child scripts via exported env vars.
# Android 15 (SDK 35) keeps existing behavior; SDK 36+ uses guarded paths.
if [ -f "$BIN/sdk_compat.sh" ]; then
    . "$BIN/sdk_compat.sh"
    smoothrom_detect_sdk
else
    SMOOTHROM_SDK=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)
    case "$SMOOTHROM_SDK" in ''|*[!0-9]*) SMOOTHROM_SDK=0 ;; esac
    export SMOOTHROM_SDK
    if [ "$SMOOTHROM_SDK" -ge 36 ] 2>/dev/null; then SMOOTHROM_SDK36=1; else SMOOTHROM_SDK36=0; fi
    export SMOOTHROM_SDK36
fi

# Read version from the module's own VERSION file (injected at build time).
# MODDIR is the module root, so ../VERSION would point at /data/adb/modules/VERSION
# which does not exist — that silently forced the hardcoded fallback every boot.
VERSION_FILE="$MODDIR/VERSION"
if [ -f "$VERSION_FILE" ]; then
    SMOOTHROM_VERSION="v$(cat "$VERSION_FILE" 2>/dev/null || echo "unknown")"
else
    SMOOTHROM_VERSION="v2.1"
fi

log() {
    if command -v smoothrom_log_rotate >/dev/null 2>&1; then
        smoothrom_log_rotate "/cache/smoothrom_service.log" "$(date): [SmoothROM] $*"
    else
        echo "$(date): [SmoothROM] $*" >> "/cache/smoothrom_service.log" 2>/dev/null || true
    fi
}

# ---------------------------------------------------------------------------
# Entry-level guard.
# KernelSU-Next injects "ksud services" on BOTH "on nonencrypted" and
# "on property:vold.decrypt=trigger_restart_framework". On this device both
# fire, so service.sh can be started twice at the same instant. Only the
# winner may continue; the loser exits before spawning anything.
# ---------------------------------------------------------------------------
SERVICE_LOCK=/data/local/tmp/smoothrom_service.lock
SERVICE_LOCK_HELD=0

release_service_lock() {
    if [ "$SERVICE_LOCK_HELD" = "1" ]; then
        rm -rf "$SERVICE_LOCK"
        SERVICE_LOCK_HELD=0
    fi
}
# EXIT cleans up on normal exit; INT/TERM must ALSO exit, otherwise the lock is
# removed while the process stays alive — a zombie-with-no-lock that allows a
# second service.sh to start duplicate daemons.
trap release_service_lock EXIT
trap 'release_service_lock; exit 0' INT TERM

acquire_service_lock() {
    if mkdir "$SERVICE_LOCK" 2>/dev/null; then
        echo "$$" > "$SERVICE_LOCK/pid"
        SERVICE_LOCK_HELD=1
        return 0
    fi
    # Stale lock left by a killed previous run? Recover only if its PID is gone.
    if [ -f "$SERVICE_LOCK/pid" ]; then
        local old
        old=$(cat "$SERVICE_LOCK/pid" 2>/dev/null)
        if [ -z "$old" ] || [ ! -d "/proc/$old" ]; then
            rm -rf "$SERVICE_LOCK"
            if mkdir "$SERVICE_LOCK" 2>/dev/null; then
                echo "$$" > "$SERVICE_LOCK/pid"
                SERVICE_LOCK_HELD=1
                return 0
            fi
        fi
    fi
    log "SKIP: another service.sh instance holds $SERVICE_LOCK"
    exit 0
}
acquire_service_lock

log "SmoothROM $SMOOTHROM_VERSION module starting (MODPATH=$MODPATH, SDK=$SMOOTHROM_SDK, Android16=$([ "$SMOOTHROM_SDK36" = 1 ] && echo yes || echo no))"

# Wait for boot completion
while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 1
done

sleep 5

# Helper: start a module script only once. ALL scripts use this guarded path:
# the old unguarded run_script() allowed duplicate daemons when service.sh was
# invoked twice (manual re-run or KernelSU-Next double-invocation).
# Helper: start a daemon only once.
# mkdir is atomic, so two concurrent service.sh runs cannot both win.
# The lock dir is handed to the child via SMOOTHROM_LOCK_OWNED=1 and removed
# by the child's EXIT trap. A stale lock is recovered if its owner PID is dead.
run_script_once() {
    local name="$1"
    local script_path="$BIN/$name"
    local pidlock="/data/local/tmp/smoothrom_${name%.sh}.pid"
    local lockdir="/data/local/tmp/smoothrom_${name%.sh}.lock"

    if [ ! -f "$script_path" ]; then
        log "SKIP $name (not found at $script_path)"
        return 0
    fi

    # (a) Atomic lock — only one launcher can own this directory.
    if ! mkdir "$lockdir" 2>/dev/null; then
        if [ -f "$lockdir/pid" ]; then
            local owner
            owner=$(cat "$lockdir/pid" 2>/dev/null)
            if [ -z "$owner" ] || [ ! -d "/proc/$owner" ]; then
                rm -rf "$lockdir"
                if ! mkdir "$lockdir" 2>/dev/null; then
                    log "SKIP $name (lockdir re-check lost)"
                    return 0
                fi
            else
                log "SKIP $name (lockdir held by PID $owner)"
                return 0
            fi
        else
            log "SKIP $name (lockdir exists)"
            return 0
        fi
    fi

    # (b) PID lockfile: a daemon started the old way may still be alive.
    if [ -f "$pidlock" ]; then
        local oldpid
        oldpid=$(cat "$pidlock" 2>/dev/null)
        if [ -n "$oldpid" ] && [ -d "/proc/$oldpid" ]; then
            local cmdline
            cmdline=$(tr '\0' ' ' < "/proc/$oldpid/cmdline" 2>/dev/null)
            case "$cmdline" in
                *"$script_path"*)
                    log "SKIP $name (lockfile PID $oldpid alive on full path)"
                    rm -rf "$lockdir"
                    return 0
                    ;;
                *)
                    log "INFO stale lockfile PID $oldpid (not our script) - ignoring"
                    ;;
            esac
        fi
    fi

    # (c) Full-path process match via pgrep -f (not a bare script name).
    if command -v pgrep >/dev/null 2>&1; then
        if pgrep -f "$script_path" >/dev/null 2>&1; then
            log "SKIP $name (full-path match already running)"
            rm -rf "$lockdir"
            return 0
        fi
    fi

    # (d) Fallback: full-path match via ps (no pgrep dependency).
    if ps -A -o args 2>/dev/null | grep -F "$script_path" | grep -v grep >/dev/null 2>&1; then
        log "SKIP $name (ps full-path match already running)"
        rm -rf "$lockdir"
        return 0
    fi

    # Launch and hand the atomic lock to the child.
    SMOOTHROM_LOCK_OWNED=1 /system/bin/sh "$script_path" &
    local newpid=$!
    echo "$newpid" > "$pidlock"
    echo "$newpid" > "$lockdir/pid"
    log "Started $name (PID $newpid, path $script_path)"
}

log "Starting SmoothROM services from module bin..."

# Performance / battery / memory
run_script_once "99-battery-optimize"
run_script_once "ram_management.sh"
run_script_once "thermal_guard.sh"
run_script_once "network_optimizer.sh"
run_script_once "ui_enhancements.sh"
run_script_once "network_privacy.sh"
run_script_once "privacy_guard.sh"
run_script_once "display_freq_cap.sh"

# Monitoring / logging daemons (all guarded - no duplicates)
run_script_once "battery_health_logger.sh"
run_script_once "thermal_monitor.sh"
run_script_once "wake_lock_detector.sh"
run_script_once "boot_analyzer.sh"
run_script_once "logcat_persistent.sh"

# Debloat runs after boot settles (30s). Guarded with an atomic lock so a
# second service.sh cannot spawn a duplicate debloat pass.
DEBLOAT_LOCK=/data/local/tmp/smoothrom_debloat.lock
if mkdir "$DEBLOAT_LOCK" 2>/dev/null; then
    (
        echo "$$" > "$DEBLOAT_LOCK/pid"
        sleep 30
        if [ -f "$BIN/debloat.sh" ]; then
            /system/bin/sh "$BIN/debloat.sh"
            log "Debloat completed"
        fi
        rm -rf "$DEBLOAT_LOCK"
    ) &
else
    _old=$(cat "$DEBLOAT_LOCK/pid" 2>/dev/null || echo "")
    if [ -z "$_old" ] || [ ! -d "/proc/$_old" ]; then
        rm -rf "$DEBLOAT_LOCK"
        log "stale debloat lock recovered"
    else
        log "SKIP debloat (already scheduled, PID $_old)"
    fi
fi

log "SmoothROM $SMOOTHROM_VERSION all services started from module bin"
exit 0
