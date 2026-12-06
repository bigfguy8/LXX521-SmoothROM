#!/bin/sh
# SmoothROM v2.5.0 runtime simulation.
# Mocks `cmd overlay`, `settings`, `getprop` and `am` to exercise the real
# library logic without a device: pack idempotency, firmware resource gating,
# prefix cleanup, and gesture backup/restore.
set -u
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/srom-sim.XXXXXX") || exit 1
trap 'rm -rf "$TMP"' EXIT

STATE="$TMP/state"
BIN="$TMP/bin"
mkdir -p "$STATE/ov" "$BIN"
: > "$STATE/base"
: > "$STATE/settings"

pass() { printf '  ok   %s\n' "$1"; }
fail() { printf '  FAIL %s\n' "$1"; FAILED=$((FAILED + 1)); }
FAILED=0
TOTAL=$(grep -cE '^[[:space:]]*srom_(sysui|fw)[[:space:]]' "$ROOT/lib/srom_lib.sh")
SB=$(awk '/^srom_pack_statusbar\(\)/ {on=1;next} /^}/ {on=0} on && /srom_(sysui|fw) / {c++} END {print c+0}' "$ROOT/lib/srom_lib.sh")

# ---- mock: cmd -----------------------------------------------------------
cat > "$BIN/cmd" <<'MOCK'
#!/bin/sh
S="$MOCK_STATE"
[ "$1" = "overlay" ] || exit 1
shift
case "$1" in
  list)
    for f in "$S"/ov/*; do
      [ -f "$f" ] || continue
      n=${f##*/}
      if [ -f "$S/enabled/$n" ]; then printf '[x] com.android.shell:%s\n' "$n"
      else printf '[ ] com.android.shell:%s\n' "$n"; fi
    done
    exit 0 ;;
  lookup)
    pkg=$2; res=$3
    # Match Android 15: the resource must be fully qualified.
    case "$res" in
      "$pkg":*) res=${res#"$pkg":} ;;
      *) echo "Error: bad resource name, doesn't match package:type/name" >&2; exit 1 ;;
    esac
    for f in "$S"/ov/*; do
      [ -f "$f" ] || continue
      n=${f##*/}
      IFS='|' read -r p r v e < "$f"
      if [ "$p" = "$pkg" ] && [ "$r" = "$res" ] && [ -f "$S/enabled/$n" ]; then
        printf '%s\n' "$v"; exit 0
      fi
    done
    line=$(grep -F "$pkg:$res=" "$S/base" 2>/dev/null | head -n1)
    if [ -n "$line" ]; then
      printf '%s\n' "${line#*=}"; exit 0
    fi
    exit 1 ;;
  fabricate)
    shift
    while [ $# -gt 0 ]; do
      case "$1" in
        --user) shift 2 ;;
        --target) pkg=$2; shift 2 ;;
        --name) name=$2; shift 2 ;;
        *) break ;;
      esac
    done
    res=$1; val=$3
    mkdir -p "$S/enabled"
    printf '%s|%s|%s|0\n' "$pkg" "${res#*:}" "$val" > "$S/ov/$name"
    exit 0 ;;
  enable|disable)
    for a in "$@"; do n=${a#com.android.shell:}; n=${n#--user}; done
    # last non-flag argument is the overlay name
    for a in "$@"; do case "$a" in --user|0) ;; *) n=${a#com.android.shell:} ;; esac; done
    mkdir -p "$S/enabled"
    if [ "$1" = "enable" ]; then
      [ -f "$S/ov/$n" ] && : > "$S/enabled/$n"
    else
      rm -f "$S/enabled/$n"
    fi
    exit 0 ;;
esac
exit 1
MOCK

# ---- mock: settings ------------------------------------------------------
cat > "$BIN/settings" <<'MOCK'
#!/bin/sh
S="$MOCK_STATE"
op=$1; ns=$2; key=$3; val=$4
case "$op" in
  get)
    v=$(grep -F "$key=" "$S/settings" 2>/dev/null | head -n1 | cut -d= -f2-)
    printf '%s\n' "${v:-null}"; exit 0 ;;
  put)
    grep -vF "$key=" "$S/settings" > "$S/settings.new" 2>/dev/null || :
    printf '%s=%s\n' "$key" "$val" >> "$S/settings.new"
    mv "$S/settings.new" "$S/settings"; exit 0 ;;
  delete)
    grep -vF "$key=" "$S/settings" > "$S/settings.new" 2>/dev/null || :
    mv "$S/settings.new" "$S/settings"; exit 0 ;;
esac
exit 1
MOCK

cat > "$BIN/getprop" <<'MOCK'
#!/bin/sh
case "$1" in
  ro.build.version.sdk) echo 35 ;;
  sys.boot_completed) echo 1 ;;
  *) echo "" ;;
esac
MOCK

cat > "$BIN/am" <<'MOCK'
#!/bin/sh
exit 0
MOCK

chmod 0755 "$BIN"/cmd "$BIN"/settings "$BIN"/getprop "$BIN"/am
export PATH="$BIN:$PATH"
export MOCK_STATE="$STATE"

# Seed the mock firmware with every resource the library knows about.
awk '
/^[[:space:]]*srom_sysui[[:space:]]/ { print "com.android.systemui:" $3 }
/^[[:space:]]*srom_fw[[:space:]]/    { print "android:" $3 }
' "$ROOT/lib/srom_lib.sh" | sort -u | sed 's/$/=0xffffffff/' > "$STATE/base"

# Seed an existing gesture setting to prove backup/restore.
printf 'navigation_mode=1\ntheme_customization_overlay_packages=color_source=home_wallpaper\n' > "$STATE/settings"

# Seed a legacy v2.2.x overlay that must be neutralised by v2.5.0.
cmd overlay fabricate --target com.android.systemui --name ios_glass_legacy \
    com.android.systemui:color/status_bar_clock_color 0x1c 0xFF000000 >/dev/null 2>&1
cmd overlay enable com.android.shell:ios_glass_legacy >/dev/null 2>&1

TMP="$TMP" STATE="$STATE" ROOT="$ROOT" sh -c '
. "$ROOT/lib/srom_lib.sh"
SROM_STATE_DIR="$STATE"
SROM_LOG_FILE=/dev/null
export SROM_STATE_DIR SROM_LOG_FILE
srom_detect_sdk
srom_pack_all
' >/dev/null 2>&1

n=$(ls "$STATE/ov" 2>/dev/null | grep -c '^srom250_' || true)
if [ "$n" -eq "$TOTAL" ]; then pass "first run fabricated $TOTAL overlays"; else fail "first run fabricated $n overlays (expected $TOTAL)"; fi

en=$(ls "$STATE/enabled" 2>/dev/null | wc -l | tr -d ' ')
if [ "$en" -eq "$TOTAL" ]; then pass "all $TOTAL overlays enabled"; else fail "$en overlays enabled"; fi
if [ -f "$STATE/enabled/ios_glass_legacy" ]; then
    fail "legacy v2.2.x overlay left enabled"
else
    pass "legacy v2.2.x overlay disabled"
fi

# Second run must be a no-op (no new overlays, same enabled set).
TMP="$TMP" STATE="$STATE" ROOT="$ROOT" sh -c '
. "$ROOT/lib/srom_lib.sh"
SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
export SROM_STATE_DIR SROM_LOG_FILE
srom_pack_all
' >/dev/null 2>&1
n2=$(ls "$STATE/ov" 2>/dev/null | grep -c '^srom250_' || true)
[ "$n2" -eq "$TOTAL" ] && pass "second run is idempotent (no duplicate overlays)" || fail "second run created $((n2 - TOTAL)) duplicates"

# Unknown firmware resources must be skipped without failure.
res=$(TMP="$TMP" STATE="$STATE" ROOT="$ROOT" sh -c '
. "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
srom_detect_sdk
srom_sysui sim_missing color/definitely_absent 0xFF123456
echo "rc=$?"
' 2>/dev/null | tail -n1)
[ "$res" = "rc=0" ] && pass "missing resource skipped safely" || fail "missing resource returned $res"
[ -f "$STATE/ov/sim_missing" ] && fail "overlay created for missing resource" || pass "no overlay for missing resource"

# Prefix cleanup disables only the requested pack.
TMP="$TMP" STATE="$STATE" ROOT="$ROOT" sh -c '
. "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
srom_disable_prefix srom250_sb_
' >/dev/null 2>&1
sb=$(ls "$STATE/enabled" 2>/dev/null | grep -c '^srom250_sb_' || true)
others=$(ls "$STATE/enabled" 2>/dev/null | grep -vc '^srom250_sb_' || true)
[ "$sb" -eq 0 ] && pass "prefix cleanup removed status bar overlays" || fail "$sb status bar overlays still enabled"
[ "$others" -eq "$((TOTAL - SB))" ] && pass "prefix cleanup left other overlays untouched" || fail "$others non-statusbar overlays remain (expected $((TOTAL - SB)))"

# disabled.conf: a listed pack is skipped and its overlays stay disabled.
printf 'statusbar\n' > "$STATE/disabled.conf"
TMP="$TMP" STATE="$STATE" ROOT="$ROOT" sh -c '
. "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
srom_pack_all
' >/dev/null 2>&1
d=$(ls "$STATE/enabled" 2>/dev/null | grep -c '^srom250_sb_' || true)
[ "$d" -eq 0 ] && pass "disabled.conf keeps status bar disabled" || fail "$d status bar overlays re-enabled"
tot=$(ls "$STATE/enabled" 2>/dev/null | wc -l | tr -d ' ')
[ "$tot" -eq "$((TOTAL - SB))" ] && pass "disabled.conf leaves other packs enabled" || fail "$tot overlays enabled with statusbar disabled"

# Removing the entry re-enables the pack on the next run.
rm -f "$STATE/disabled.conf"
TMP="$TMP" STATE="$STATE" ROOT="$ROOT" sh -c '
. "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
srom_pack_all
' >/dev/null 2>&1
tot=$(ls "$STATE/enabled" 2>/dev/null | wc -l | tr -d ' ')
[ "$tot" -eq "$TOTAL" ] && pass "removing disabled.conf restores all $TOTAL" || fail "$tot overlays enabled after re-enable"

# Gesture config: ENABLE=0 must not touch settings.
printf 'ENABLE=0\nsecure:navigation_mode=2\n' > "$STATE/gestures.conf"
TMP="$TMP" STATE="$STATE" ROOT="$ROOT" sh -c '
. "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
srom_gesture_config "$STATE/gestures.conf" srom240_gestures
' >/dev/null 2>&1
v=$(grep -F 'navigation_mode=' "$STATE/settings" | cut -d= -f2)
[ "$v" = "1" ] && pass "ENABLE=0 leaves settings untouched" || fail "ENABLE=0 changed navigation_mode to $v"

# Gesture config: ENABLE=1 applies and backs up.
printf 'ENABLE=1\nsecure:navigation_mode=2\n' > "$STATE/gestures.conf"
TMP="$TMP" STATE="$STATE" ROOT="$ROOT" sh -c '
. "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
srom_gesture_config "$STATE/gestures.conf" srom240_gestures
' >/dev/null 2>&1
v=$(grep -F 'navigation_mode=' "$STATE/settings" | cut -d= -f2)
[ "$v" = "2" ] && pass "ENABLE=1 applies navigation_mode=2" || fail "ENABLE=1 produced navigation_mode=$v"
[ -f "$STATE/backup/srom240_gestures.navigation_mode" ] && pass "original value backed up" || fail "backup file missing"
bv=$(cat "$STATE/backup/srom240_gestures.navigation_mode" 2>/dev/null)
[ "$bv" = "1" ] && pass "backup contains original value" || fail "backup contains '$bv'"

# Uninstall restore.
TMP="$TMP" STATE="$STATE" ROOT="$ROOT" sh -c '
. "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
srom_setting_restore_all srom240_gestures
' >/dev/null 2>&1
v=$(grep -F 'navigation_mode=' "$STATE/settings" | cut -d= -f2)
[ "$v" = "1" ] && pass "uninstall restored navigation_mode=1" || fail "restore produced navigation_mode=$v"
[ -f "$STATE/backup/srom240_gestures.navigation_mode" ] && fail "backup not cleaned" || pass "backup cleaned after restore"

# Theme-source backup/restore (written by srom_fix_dynamic_palette).
t=$(grep -F 'theme_customization_overlay_packages=' "$STATE/settings" | cut -d= -f2-)
[ "$t" = "{}" ] && pass "wallpaper theme source cleared" || fail "theme source is '$t'"
[ -f "$STATE/backup/srom240_theme.theme_customization_overlay_packages" ] \
    && pass "theme source backed up" || fail "theme source backup missing"
TMP="$TMP" STATE="$STATE" ROOT="$ROOT" sh -c '
. "$ROOT/lib/srom_lib.sh"; SROM_STATE_DIR="$STATE"; SROM_LOG_FILE=/dev/null
srom_setting_restore_all srom240_theme
' >/dev/null 2>&1
t=$(grep -F 'theme_customization_overlay_packages=' "$STATE/settings" | cut -d= -f2-)
[ "$t" = "color_source=home_wallpaper" ] && pass "theme source restored" || fail "theme source restore produced '$t'"

printf '\n'
[ "$FAILED" -eq 0 ] && { echo "Runtime simulation passed."; exit 0; }
echo "$FAILED simulation check(s) failed."
exit 1
