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
      id=""
      IFS='|' read -r _p _r _v _t id < "$f" 2>/dev/null || :
      [ -n "$id" ] || id="com.android.shell:$n"
      if [ -f "$S/enabled/$n" ]; then printf '[x] %s\n' "$id"
      else printf '%s %s\n' '---' "$id"; fi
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
      IFS='|' read -r p r v t id < "$f"
      if [ "$p" = "$pkg" ] && [ "$r" = "$res" ] && [ -f "$S/enabled/$n" ]; then
        if [ "$t" = "0x05" ] || [ "$t" = "5" ]; then
          num=$((v))
          dp=$(( (num >> 8) & 0xffffff ))
          printf '%s.0dip\n' "$dp"
        else
          printf '%s\n' "$v"
        fi
        exit 0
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
    res=$1; type=$2; val=$3
    mkdir -p "$S/enabled"
    printf '%s|%s|%s|%s|%s\n' "$pkg" "${res#*:}" "$val" "$type" \
        "com.android.shell:$name" > "$S/ov/$name"
    exit 0 ;;
  enable|disable)
    op=$1; shift
    id=""
    for a in "$@"; do
      case "$a" in
        --user|0) ;;
        *) id=$a ;;
      esac
    done
    mkdir -p "$S/enabled"
    for f in "$S"/ov/*; do
      [ -f "$f" ] || continue
      rid=""
      IFS='|' read -r _p _r _v _t rid < "$f" 2>/dev/null || :
      [ -n "$rid" ] || rid="com.android.shell:${f##*/}"
      [ "$rid" = "$id" ] || continue
      n=${f##*/}
      if [ "$op" = "enable" ]; then
        : > "$S/enabled/$n"
      else
        rm -f "$S/enabled/$n"
      fi
    done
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
  ro.build.version.sdk) echo "${MOCK_SDK:-35}" ;;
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
    /^[[:space:]]*srom_sysui(_int|_dim)?[[:space:]]/ { print "com.android.systemui:" $3 }
    /^[[:space:]]*srom_fw(_int|_dim)?[[:space:]]/    { print "android:" $3 }
    ' "$ROOT/lib/srom_lib.sh" | sort -u | sed 's/$/=0xffffffff/' > "$STATE/base"
}
