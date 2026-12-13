#!/system/bin/sh
# shellcheck shell=sh disable=SC3043,SC2046,SC2086
# Display-Aware Big-Cluster Frequency Cap (single instance, guarded by run_script_once)
# Display OFF/DOZE -> cap the discovered big policy to ~1.5 GHz (mid-tier).
# Display ON/AWAKE -> restore that policy's stock max (2.5 GHz on LXX521).
# Charging + cool -> relax the cap; charging + hot -> keep normal capping.

# SDK detection (inherited from service.sh; re-detected on direct launch).
[ -f "${0%/*}/sdk_compat.sh" ] && . "${0%/*}/sdk_compat.sh"
smoothrom_detect_sdk 2>/dev/null || true
# Dynamic policy / charging / thermal / log-rotation helpers.
[ -f "${0%/*}/tuning_common.sh" ] && . "${0%/*}/tuning_common.sh"

LOG=/cache/display_freq_cap.log
SAFE_TEMP_MC=${SMOOTHROM_SAFE_TEMP_MC:-45000}

# Discover the big cluster by highest cpuinfo_max_freq — no hardcoded policy4.
BIG=""
BEST=0
for _p in $(smoothrom_policies); do
    _m=$(cat "$_p/cpuinfo_max_freq" 2>/dev/null || echo 0)
    case "$_m" in ''|*[!0-9]*) continue ;; esac
    if [ "$_m" -gt "$BEST" ]; then BEST=$_m; BIG=$_p; fi
done
[ -z "$BIG" ] && [ -f /sys/devices/system/cpu/cpufreq/policy4/scaling_max_freq ] && BIG=/sys/devices/system/cpu/cpufreq/policy4

if [ -n "$BIG" ]; then
    MAXF=$BIG/scaling_max_freq
    HWMAX=$BIG/cpuinfo_max_freq
    AVAIL=$BIG/scaling_available_frequencies
else
    MAXF=/sys/devices/system/cpu/cpufreq/policy4/scaling_max_freq
    HWMAX=/sys/devices/system/cpu/cpufreq/policy4/cpuinfo_max_freq
    AVAIL=/sys/devices/system/cpu/cpufreq/policy4/scaling_available_frequencies
fi

# Pick the mid-tier cap from available frequencies (prefer 1500000, then 1400000).
CAP=0
for f in $(cat "$AVAIL" 2>/dev/null); do
    if [ "$f" = "1500000" ]; then CAP=1500000; break; fi
done
if [ "$CAP" = "0" ]; then
    for f in $(cat "$AVAIL" 2>/dev/null); do
        if [ "$f" = "1400000" ]; then CAP=1400000; break; fi
    done
fi
[ "$CAP" = "0" ] && CAP=1500000

STOCK=$(cat "$HWMAX" 2>/dev/null)
[ -z "$STOCK" ] && STOCK=$(cat "$MAXF" 2>/dev/null)

# Single-instance atomic lock (mirrors privacy_guard.sh). service.sh hands
# over the lock via SMOOTHROM_LOCK_OWNED=1; a direct launch creates it here.
LOCKDIR=/data/local/tmp/smoothrom_display_freq_cap.lock
if [ "${SMOOTHROM_LOCK_OWNED:-0}" = "1" ]; then
    [ -d "$LOCKDIR" ] || mkdir "$LOCKDIR" 2>/dev/null || exit 0
else
    mkdir "$LOCKDIR" 2>/dev/null || {
        echo "SKIP: display_freq_cap.sh already running"
        exit 0
    }
fi
echo "$$" > "$LOCKDIR/pid"

log() { smoothrom_log_rotate "$LOG" "$(date): $*"; }

restore_stock() {
    if [ -f "$MAXF" ] && [ -n "$STOCK" ]; then
        printf '%s\n' "$STOCK" > "$MAXF" 2>/dev/null || true
        log "display ON/charging -> restored scaling_max_freq=$STOCK (cap=$CAP)"
    fi
}

# Always restore on exit so a killed daemon never leaves the device capped.
# INT/TERM must exit after cleanup — removing the lock without exiting leaves a
# live daemon with no lock, so a second service.sh can start a duplicate.
trap 'restore_stock; rm -rf "$LOCKDIR"' EXIT
trap 'restore_stock; rm -rf "$LOCKDIR"; exit 0' INT TERM

log "=== display_freq_cap started (cap=$CAP, stock=$STOCK, policy=$BIG, SDK=${SMOOTHROM_SDK:-unknown}, safe_temp=${SAFE_TEMP_MC}mc) ==="
STATE=""

# Wakefulness detection: Android 15 uses dumpsys power / mWakefulness.
# Android 16 may move this to dumpsys display / mScreenState. If neither is
# readable, default to AWAKE so the big cluster is never left capped.
detect_wake_state() {
    local _w
    _w=$(dumpsys power 2>/dev/null | grep -i "mWakefulness=" | head -1)
    case "$_w" in
        *Awake*|*Interactive*) echo AWAKE; return ;;
        *Asleep*|*Doze*|*Dreaming*) echo OFF; return ;;
    esac

    if [ "${SMOOTHROM_SDK36:-0}" = "1" ]; then
        _w=$(dumpsys display 2>/dev/null | grep -i "mScreenState=" | head -1)
        case "$_w" in
            *ON*) echo AWAKE; return ;;
            *OFF*|*DOZE*) echo OFF; return ;;
        esac
    fi

    echo AWAKE
}

while true; do
    # Charging while cool relaxes the cap; hot silicon keeps the normal cap.
    if smoothrom_is_charging; then
        _temp=$(smoothrom_max_cpu_temp_mc)
        if [ "$_temp" -lt "$SAFE_TEMP_MC" ]; then
            NEW=CHARGING_FAST
        else
            NEW=$(detect_wake_state)
        fi
    else
        NEW=$(detect_wake_state)
    fi

    if [ "$NEW" != "$STATE" ]; then
        case "$NEW" in
            OFF)
                if [ -f "$MAXF" ]; then
                    printf '%s\n' "$CAP" > "$MAXF" 2>/dev/null || true
                    log "display OFF/DOZE -> capped scaling_max_freq=$CAP (now $(cat "$MAXF" 2>/dev/null))"
                fi
                ;;
            CHARGING_FAST)
                restore_stock
                log "charging + CPU ${_temp}mc < ${SAFE_TEMP_MC}mc -> cap relaxed"
                ;;
            *)
                restore_stock
                ;;
        esac
        STATE="$NEW"
    fi

    sleep 2
done
