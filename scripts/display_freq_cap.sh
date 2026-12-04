#!/system/bin/sh
# shellcheck shell=sh disable=SC3043,SC2046,SC2086
# Display-Aware Big-Cluster Frequency Cap (single instance, guarded by run_script_once)
# When display is OFF/DOZE  -> cap policy4 scaling_max_freq to ~1.5 GHz (mid-tier)
# When display is ON/AWAKE  -> restore stock max (cpuinfo_max_freq, 2.5 GHz)

POLICY=/sys/devices/system/cpu/cpufreq/policy4
MAXF=$POLICY/scaling_max_freq
HWMAX=$POLICY/cpuinfo_max_freq
AVAIL=$POLICY/scaling_available_frequencies
LOG=/cache/display_freq_cap.log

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

log "=== display_freq_cap started (cap=$CAP, stock=$STOCK) ==="
STATE=""

while true; do
    WAKE=$(dumpsys power 2>/dev/null | grep -i "mWakefulness=" | head -1)
    case "$WAKE" in
        *Awake*)
            NEW=AWAKE
            ;;
        *)
            NEW=OFF
            ;;
    esac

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