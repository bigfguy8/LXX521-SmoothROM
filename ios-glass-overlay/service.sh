#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# ios-glass-overlay — Systemless Runtime Resource Overlay for LXX521 (MT6878, Android 15)
# Uses `cmd overlay fabricate` — no /system writes (read-only EROFS safe).
# Single-instance guarded via PID lockfile + full-path process match.
# Logs status to /cache/ios_glass_overlay.log

MODDIR=${0%/*}
LOG=/cache/ios_glass_overlay.log
LOCK=/data/local/tmp/ios_glass_overlay.pid

log() { echo "$(date): ios-glass: $*" >> "$LOG"; }

# ---- Single-instance guard (PID lockfile + full-path process match) ----
if [ -f "$LOCK" ]; then
    OLD=$(cat "$LOCK" 2>/dev/null || true)
    if [ -n "$OLD" ] && [ -d "/proc/$OLD" ]; then
        CMDLINE=$(tr '\0' ' ' < "/proc/$OLD/cmdline" 2>/dev/null || true)
        case "$CMDLINE" in
            *"$MODDIR/service.sh"*)
                log "SKIP: already running (PID $OLD, full-path match)"
                exit 0
                ;;
        esac
    fi
fi

# Process guard: verify the lockfile PID is a live shell running OUR script.
# If the PID is alive but its cmdline does NOT reference our script, treat as stale.
if [ -f "$LOCK" ]; then
    OLD=$(cat "$LOCK" 2>/dev/null || true)
    if [ -n "$OLD" ] && [ -d "/proc/$OLD" ]; then
        CMD=$(tr '\0' ' ' < "/proc/$OLD/cmdline" 2>/dev/null || true)
        case "$CMD" in
            *"$MODDIR/service.sh"*)
                log "SKIP: live instance (PID $OLD)"
                exit 0
                ;;
            *)
                log "stale lockfile PID $OLD — removing"
                rm -f "$LOCK"
                ;;
        esac
    else
        log "stale lockfile (PID $OLD not alive) — removing"
        rm -f "$LOCK"
    fi
fi

echo $$ > "$LOCK"
trap 'rm -f "$LOCK"' EXIT INT TERM

log "=== service started (MODDIR=$MODDIR) ==="

# Wait for boot completion
while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 2
done
sleep 8

# ---- Fabricated overlay definitions ----
# Syntax: cmd overlay fabricate --target android --name <name> <res> <type-id> <value>
# 0x1c = TYPE_INT_COLOR_ARGB8 (#AARRGGBB)
# Glass tint palette — subtle translucent dark tints for framework surfaces
fabricate_overlay() {
    local name="$1" res="$2" typeid="$3" value="$4"
    # Check if already fabricated & enabled
    if cmd overlay list 2>/dev/null | grep -q "com.android.shell:$name"; then
        cmd overlay enable "com.android.shell:$name" 2>/dev/null || true
        log "enabled existing overlay: $name"
        return 0
    fi
    cmd overlay fabricate --target android --name "$name" "$res" "$typeid" "$value" 2>/dev/null
    local rc=$?
    if [ $rc -eq 0 ]; then
        cmd overlay enable "com.android.shell:$name" 2>/dev/null || true
        log "fabricated+enabled: $name ($res=$value)"
    else
        log "FAILED fabricate: $name ($res) rc=$rc"
    fi
    return $rc
}

# iOS-style frosted glass — neutral surface tints
fabricate_overlay ios_glass_surface  android:color/system_neutral1_900 0x1c 0xff101418
fabricate_overlay ios_glass_surface2 android:color/system_neutral1_800 0x1c 0xff151a1f
fabricate_overlay ios_glass_accent   android:color/system_accent1_500  0x1c 0xff0a84ff
fabricate_overlay ios_glass_bg       android:color/system_background_dark 0x1c 0xff080b0e

# Log final state
log "=== Overlay state ==="
cmd overlay list 2>/dev/null | grep -i ios_glass >> "$LOG" 2>&1 || true
log "=== service complete ==="
exit 0
