#!/system/bin/sh
# shellcheck shell=sh disable=SC2009
# LXX521 TrustKernel prep: mount vendor + start TEE BEFORE TWRP decrypt
# Run from partitionmanager.cpp after Setup_Fstab_Partitions, before Decrypt_Data
# T6 paths on tmpfs - never touches encrypted /data
# PATCH A: set -eu, PID lockfile + pgrep guard, cleanup trap

set -eu

log()  { echo "prepdecrypt: $*" >&2; [ -w /dev/kmsg ] && echo "prepdecrypt: $*" > /dev/kmsg; return 0; }
fail() { log "ERROR: $*"; exit 1; }

# ---- PATCH A: single-instance guard ----
# /data is still encrypted/unmounted here, so the lock must live on tmpfs.
LOCK=/tmp/lxx521_prepdecrypt.pid
if [ ! -d /tmp ] || [ ! -w /tmp ]; then
    LOCK=/dev/lxx521_prepdecrypt.pid
fi
if [ -f "$LOCK" ]; then
    OLD=$(cat "$LOCK" 2>/dev/null || true)
    if [ -n "$OLD" ] && [ -d "/proc/$OLD" ]; then
        log "already running (PID $OLD) - skipping duplicate"
        exit 0
    fi
fi
echo $$ > "$LOCK"

# Cleanup trap: release lockfile and unmount partitions on failure/exit
cleanup() {
    rc=$?
    rm -f "$LOCK" 2>/dev/null || true
    # Only unmount on failure (rc != 0) to avoid disturbing a successful decrypt
    if [ "$rc" -ne 0 ]; then
        for mp in /mnt/vendor/protect_f /mnt/vendor/persist /vendor; do
            grep -q " $mp " /proc/mounts 2>/dev/null && umount "$mp" 2>/dev/null || true
        done
        log "cleanup executed (rc=$rc)"
    fi
    exit $rc
}
trap cleanup EXIT INT TERM

# ---- helpers ----
wait_for_path() {
    p="$1"; t="$2"; c=0
    while [ "$c" -lt "$t" ]; do [ -e "$p" ] && return 0; sleep 1; c=$((c+1)); done
    return 1
}
wait_prop() {
    p="$1"; v="$2"; t="$3"; c=0
    while [ "$c" -lt "$t" ]; do [ "$(getprop "$p")" = "$v" ] && return 0; sleep 1; c=$((c+1)); done
    return 1
}
is_mounted() {
    awk -v mp="$1" '$2 == mp { f=1 } END { exit !f }' /proc/mounts
}

# Minimal recovery images may not carry the system/root account names. Treat a
# failed chown as a warning instead of aborting the whole TEE bring-up under
# `set -eu`.
safe_chown() {
    _sc_owner=$1
    shift
    if ! chown "$_sc_owner" "$@" 2>/dev/null; then
        log "WARN: chown $_sc_owner failed for $* (missing user/group or read-only mount)"
    fi
}

# ---- guarded daemon start (full-path pgrep) ----
start_once() {
    srv="$1"
    pattern="$2"
    if command -v pgrep >/dev/null 2>&1; then
        pgrep -f "$pattern" >/dev/null 2>&1 && { log "SKIP $srv (already running)"; return 0; }
    fi
    if ps -A -o args 2>/dev/null | grep -F "$pattern" | grep -v grep >/dev/null 2>&1; then
        log "SKIP $srv (ps full-path match)"; return 0
    fi
    log "starting $srv"
    start "$srv"
}

slot="$(getprop ro.boot.slot_suffix)"
case "$slot" in _a|_b) ;; *) fail "bad slot: $slot";; esac
log "slot: $slot"

# 1. vendor
mkdir -p /vendor
if ! is_mounted /vendor; then
    V="/dev/block/mapper/vendor${slot}"
    wait_for_path "$V" 15 || fail "mapper vendor missing: $V"
    mount -t erofs -o ro "$V" /vendor 2>/dev/null || mount -t ext4 -o ro "$V" /vendor 2>/dev/null || fail "vendor mount fail"
    log "vendor mounted"
fi
[ -x /vendor/bin/teed ] || fail "teed missing"

# 2. persist + protect
mkdir -p /mnt/vendor/persist /mnt/vendor/protect_f
is_mounted /mnt/vendor/persist || mount -t ext4 -o noatime,nosuid,nodev /dev/block/by-name/persist /mnt/vendor/persist || fail "persist"
is_mounted /mnt/vendor/protect_f || mount -t ext4 -o noatime,nosuid,nodev /dev/block/by-name/protect1 /mnt/vendor/protect_f || fail "protect1"
mkdir -p /mnt/vendor/persist/t6 /mnt/vendor/protect_f/tee
safe_chown system:system /mnt/vendor/persist/t6 /mnt/vendor/protect_f/tee
chmod 0770 /mnt/vendor/persist/t6 /mnt/vendor/protect_f/tee

# 3. TEE nodes
wait_for_path /dev/tkcore_admin 15 || fail "tkcore_admin missing"
wait_for_path /dev/rpmb0 15 || fail "rpmb0 missing"
safe_chown system:system /dev/tkcore_admin; chmod 0600 /dev/tkcore_admin
[ -e /dev/tkcore_client ] && { safe_chown root:system /dev/tkcore_client; chmod 0660 /dev/tkcore_client; }
safe_chown root:system /dev/rpmb0; chmod 0660 /dev/rpmb0

# 4. tmpfs t6 paths
mkdir -p /tmp/vendor/t6/fs /tmp/vendor/t6/app /tmp/vendor/t6/log
safe_chown system:system /tmp/vendor/t6 /tmp/vendor/t6/fs /tmp/vendor/t6/app /tmp/vendor/t6/log
setprop vendor.trustkernel.fs.mode 3

# 5. TEE -> KeyMint -> Gatekeeper (PATCH A: guarded starts)
start_once teed "/vendor/bin/teed"
wait_prop vendor.trustkernel.ready true 15 || fail "tee not ready"
log "tee ready"

start_once vendor.keymint-3-0-trustkernel "keymint@3.0-service.trustkernel"
wait_prop init.svc.vendor.keymint-3-0-trustkernel running 10 || fail "keymint fail"
log "keymint ready"

start_once vendor.gatekeeper "gatekeeper-service.trustkernel"
wait_prop init.svc.vendor.gatekeeper running 10 || fail "gatekeeper fail"
log "gatekeeper ready"

sleep 1
log "TEECOM completed: teed=$(getprop init.svc.teed) keymint=$(getprop init.svc.vendor.keymint-3-0-trustkernel) gk=$(getprop init.svc.vendor.gatekeeper)"
exit 0
