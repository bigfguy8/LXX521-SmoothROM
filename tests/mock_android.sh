#!/bin/sh
# Shared mock Android environment for host-side lifecycle tests.
# Always referenced via $MOCK_STATE; never touches the real device paths.

install_mocks() {
    BIN=$1
    STATE=$2
    mkdir -p "$BIN" "$STATE/ov" "$STATE/enabled"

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
    [ -n "$line" ] && { printf '%s\n' "${line#*=}"; exit 0; }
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
    op=$1; shift
    n=""
    for a in "$@"; do
      case "$a" in
        --user|0) ;;
        *) n=${a#com.android.shell:} ;;
      esac
    done
    mkdir -p "$S/enabled"
    if [ "$op" = "enable" ]; then
      [ -f "$S/ov/$n" ] && : > "$S/enabled/$n"
    else
      rm -f "$S/enabled/$n"
    fi
    exit 0 ;;
esac
exit 1
MOCK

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

    cat > "$BIN/dumpsys" <<'MOCK'
#!/bin/sh
exit 0
MOCK

    # Never let a host test kill a real SystemUI process.
    cat > "$BIN/pidof" <<'MOCK'
#!/bin/sh
exit 1
MOCK

    chmod 0755 "$BIN"/cmd "$BIN"/settings "$BIN"/getprop "$BIN"/am "$BIN"/dumpsys "$BIN"/pidof
    [ -f "$STATE/settings" ] || : > "$STATE/settings"
    [ -f "$STATE/base" ] || : > "$STATE/base"
    export PATH="$BIN:$PATH"
    export MOCK_STATE="$STATE"
}

seed_base_resources() {
    ROOT=$1
    STATE=$2
    awk '
    /^[[:space:]]*srom_sysui(_int)?[[:space:]]/ { print "com.android.systemui:" $3 }
    /^[[:space:]]*srom_fw(_int)?[[:space:]]/    { print "android:" $3 }
    ' "$ROOT/lib/srom_lib.sh" | sort -u | sed 's/$/=0xffffffff/' > "$STATE/base"
}
