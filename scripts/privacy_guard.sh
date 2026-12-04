#!/system/bin/sh
# shellcheck shell=sh disable=SC3043,SC2162
# Privacy guard — single instance, atomic mkdir lock.
# service.sh hands over an already-created lock via SMOOTHROM_LOCK_OWNED=1;
# a direct/manual launch creates the lock itself. Either way the lock is
# released on EXIT so a crash or kill cannot leave a stale instance running.

LOCKDIR=/data/local/tmp/smoothrom_privacy_guard.lock

if [ "${SMOOTHROM_LOCK_OWNED:-0}" = "1" ]; then
    # Our launcher already acquired it; recover if it vanished in a race.
    [ -d "$LOCKDIR" ] || mkdir "$LOCKDIR" 2>/dev/null || exit 0
else
    # Atomic: exactly one direct launcher can create this directory.
    mkdir "$LOCKDIR" 2>/dev/null || {
        echo "SKIP: privacy_guard.sh already running"
        exit 0
    }
fi

echo "$$" > "$LOCKDIR/pid"
# INT/TERM must exit after cleanup — removing the lock without exiting leaves a
# live daemon with no lock, so a second service.sh can start a duplicate.
trap 'rm -rf "$LOCKDIR"' EXIT
trap 'rm -rf "$LOCKDIR"; exit 0' INT TERM

cmd appops set --user 0 --uid 1000 RUN_IN_BACKGROUND ignore 2>/dev/null || true
settings put secure sensors_off_enabled 1 2>/dev/null || true
settings put secure show_sensor_privacy_indicator 1 2>/dev/null || true

# Single clipboard-clearing loop. The parent waits here so the lock stays
# alive for the whole daemon lifetime (EXIT trap only fires on real exit).
( while true; do sleep 60; cmd clipboard set "" 2>/dev/null || true; done ) &
wait
