#!/system/bin/sh
# shellcheck shell=sh disable=SC3043,SC2046,SC2086
# Display-Aware Big-Cluster Frequency Cap (single instance, guarded by run_script_once)
# When display is OFF/DOZE  -> cap policy4 scaling_max_freq to ~1.5 GHz (mid-tier)
# When display is ON/AWAKE  -> restore stock max (cpuinfo_max_freq, 2.5 GHz)

# SDK detection (inherited from service.sh; re-detected on direct launch).
[ -f "${0%/*}/sdk_compat.sh" ] && . "${0%/*}/sdk_compat.sh"
smoothrom_detect_sdk 2>/dev/null || SMOOTHROM_SDK=$(getprop ro.build.version.sdk 2>/dev/null || echo 0)

LOG=/cache/display_freq_cap.log

# Capability-based cpufreq policy discovery: Android 16 kernels may expose a
# different policy layout than policy4. Prefer policy4 (LXX521/Android 15),
# otherwise pick the first usable policy. Never hard-fail if sysfs is absent.
POLICY=/sys/devices/system/cpu/cpufreq/policy4
if [ ! -f "$POLICY/scaling_max_freq" ] || [ ! -f "$POLICY/cpuinfo_max_freq" ]; then
    for _p in /sys/devices/system/cpu/cpufreq/policy*; do
        if [ -f "$_p/scaling_max_freq" ] && [ -f "$_p/cpuinfo_max_freq" ]; then
            POLICY=$_p
            break
        fi
    done
    unset _p
fi
MAXF=$POLICY/scaling_max_freq
HWMAX=$POLICY/cpuinfo_max_freq
AVAIL=$POLICY/scaling_available_frequencies

# Pick the mid-tier cap from available frequencies (prefer 1500000, then 1400000)
CAP=0
for f in $(cat "$AVAIL" 2>/dev/null); do
    if [ "$f" = "1500000" ]; then CAP=1500000; break; fi
done
if [ "$CAP" = "0" ]; then
    for f in $(cat "$AVAIL" 2>/dev/null); do
        if [ "$f" = "1400000" ]; then CAP=1400000; break; fi
    done
fi
[ "$CAP" = "0" ] && CAP=1500000   # fallback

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

log() { echo "$(date): $*" >> "$LOG"; }

restore_stock() {
    if [ -f "$MAXF" ] && [ -n "$STOCK" ]; then
        echo "$STOCK" > "$MAXF" 2>/dev/null || true
        log "display ON -> restored scaling_max_freq=$STOCK (cap=$CAP)"
    fi
}

# Always restore on exit so a killed daemon never leaves the device capped.
# INT/TERM must exit after cleanup — removing the lock without exiting leaves a
# live daemon with no lock, so a second service.sh can start a duplicate.
trap 'restore_stock; rm -rf "$LOCKDIR"' EXIT
trap 'restore_stock; rm -rf "$LOCKDIR"; exit 0' INT TERM

log "=== display_freq_cap started (cap=$CAP, stock=$STOCK, policy=$POLICY, SDK=$SMOOTHROM_SDK) ==="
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
    NEW=$(detect_wake_state)

    if [ "$NEW" != "$STATE" ]; then
        if [ "$NEW" = "OFF" ]; then
            if [ -f "$MAXF" ]; then
                echo "$CAP" > "$MAXF" 2>/dev/null || true
                log "display OFF/DOZE -> capped scaling_max_freq=$CAP (now $(cat "$MAXF" 2>/dev/null))"
            fi
        else
            restore_stock
        fi
        STATE="$NEW"
    fi

    sleep 2
done