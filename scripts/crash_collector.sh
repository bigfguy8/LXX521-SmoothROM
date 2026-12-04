#!/system/bin/sh
# shellcheck shell=sh disable=SC2046,SC2086
# Bounded crash collector. NEVER writes an archive into the directory it is
# archiving (that caused multi-GB recursive tarballs). Keeps 2 archives only.
set -eu
[ -f "${0%/*}/tuning_compat.sh" ] && . "${0%/*}/tuning_compat.sh"
CRASH_DIR=/data/cache/crashes
TMP=/data/local/tmp
STAMP=$(date +%s)

mkdir -p "$CRASH_DIR"

# Raw artifacts first (bounded by age).
cp -R /data/tombstones/* "$CRASH_DIR/tombstones_${STAMP}_" 2>/dev/null || true
cp /data/anr/*.txt "$CRASH_DIR/anr_${STAMP}_" 2>/dev/null || true
logcat -d -f "$CRASH_DIR/logcat_${STAMP}.txt" 2>/dev/null || true
dmesg > "$CRASH_DIR/dmesg_${STAMP}.txt" 2>/dev/null || true

# Build the archive OUTSIDE the crash dir, excluding any previous archives,
# then move it in. This prevents self-inclusion and exponential growth.
cd "$CRASH_DIR"
FILES=""
for f in "$CRASH_DIR"/*; do
    [ -f "$f" ] || continue
    _b=$(basename "$f")
    case "$_b" in
        *.tar.gz|crash_*) continue ;;
    esac
    FILES="$FILES $_b"
done
if [ -n "$FILES" ]; then
    tar -czf "$TMP/crash_${STAMP}.tar.gz" $FILES 2>/dev/null || true
    if [ -s "$TMP/crash_${STAMP}.tar.gz" ]; then
        mv "$TMP/crash_${STAMP}.tar.gz" "$CRASH_DIR/crash_${STAMP}.tar.gz"
    fi
fi

# Keep only the 2 newest archives and prune raw files older than 7 days.
ls -t "$CRASH_DIR"/crash_*.tar.gz 2>/dev/null | tail -n +3 | xargs rm -f 2>/dev/null || true
find "$CRASH_DIR" -maxdepth 1 -type f ! -name '*.tar.gz' -mtime +7 -delete 2>/dev/null || true

smoothrom_log_rotate /cache/crash_collector.log "$(date): crash artifacts collected, 2 archives max, 7-day raw retention"
exit 0
