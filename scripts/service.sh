#!/system/bin/sh
# SmoothROM v2.1 KernelSU Module Service
# Runs all tuning/debloat/monitoring scripts directly from the module path.
# No dependency on /system/bin magic-mount (works even if module mount is off).

MODDIR=${0%/*}
MODPATH=$MODDIR
BIN="$MODPATH/system/bin"

log() {
    echo "[SmoothROM] $*"
}

log "SmoothROM v2.1 module starting (MODPATH=$MODPATH)"

# Wait for boot completion
while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 1
done

sleep 5

# Helper: run a module script if present (never hard-fail the service)
run_script() {
    local name="$1"
    if [ -f "$BIN/$name" ]; then
        /system/bin/sh "$BIN/$name" &
        log "Started $name"
    else
        log "SKIP $name (not found)"
    fi
}

# Helper: run a script only if no live instance exists.
# Guards with BOTH a PID lockfile AND a full-path process match, so a bare
# script name in some unrelated process can never suppress our script.
run_script_once() {
    local name="$1"
    local script_path="$BIN/$name"                       # full module path
    local lock="/data/local/tmp/smoothrom_${name%.sh}.pid"

    if [ ! -f "$script_path" ]; then
        log "SKIP $name (not found at $script_path)"
        return 0
    fi

    # (a) PID lockfile: if the recorded PID is still alive AND its cmdline
    #     still references our full script path, skip.
    if [ -f "$lock" ]; then
        local oldpid
        oldpid=$(cat "$lock" 2>/dev/null)
        if [ -n "$oldpid" ] && [ -d "/proc/$oldpid" ]; then
            local cmdline
            cmdline=$(tr '\0' ' ' < "/proc/$oldpid/cmdline" 2>/dev/null)
            case "$cmdline" in
                *"$script_path"*)
                    log "SKIP $name (lockfile PID $oldpid alive on full path)"
                    return 0
                    ;;
                *)
                    log "INFO stale lockfile PID $oldpid (not our script) - ignoring"
                    ;;
            esac
        fi
    fi

    # (b) Full-path process match via pgrep -f (not a bare script name).
    if command -v pgrep >/dev/null 2>&1; then
        if pgrep -f "$script_path" >/dev/null 2>&1; then
            log "SKIP $name (full-path match already running)"
            return 0
        fi
    fi

    # (c) Fallback: full-path match via ps (no pgrep dependency).
    if ps -A -o args 2>/dev/null | grep -F "$script_path" | grep -v grep >/dev/null 2>&1; then
        log "SKIP $name (ps full-path match already running)"
        return 0
    fi

    # Launch and record PID
    /system/bin/sh "$script_path" &
    local newpid=$!
    echo "$newpid" > "$lock"
    log "Started $name (PID $newpid, path $script_path)"
}

log "Starting SmoothROM services from module bin..."

# Performance / battery / memory
run_script "99-battery-optimize"
run_script "ram_management.sh"
run_script "thermal_guard.sh"
run_script "network_optimizer.sh"
run_script "ui_enhancements.sh"
run_script "network_privacy.sh"

# Guarded: only ONE privacy_guard.sh instance allowed (full-path guarded)
run_script_once "privacy_guard.sh"

# Guarded: display-aware big-cluster frequency cap (auto-restores on wake)
run_script_once "display_freq_cap.sh"

# Monitoring / logging daemons
run_script "battery_health_logger.sh"
run_script "thermal_monitor.sh"
run_script "wake_lock_detector.sh"
run_script "boot_analyzer.sh"
run_script "crash_collector.sh"
run_script "logcat_persistent.sh"

# Debloat runs after boot settles (30s)
(
    sleep 30
    if [ -f "$BIN/debloat.sh" ]; then
        /system/bin/sh "$BIN/debloat.sh"
        log "Debloat completed"
    fi
) &

log "SmoothROM v2.1 all services started from module bin"
exit 0
