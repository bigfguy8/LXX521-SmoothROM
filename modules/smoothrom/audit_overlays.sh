#!/system/bin/sh
# shellcheck shell=sh disable=SC3043
# Read-only audit of SmoothROM glass overlays. Run via su -c.
# Fails loudly on duplicate fabrications, wrong owners, or wrong ARGB values.
set -eu

EXPECTED_NAMES="ios_glass_clock ios_glass_shade ios_glass_surface ios_glass_navbar \
ios_glass_notification ios_glass_surface2 ios_glass_accent ios_glass_accent2 \
ios_glass_accent3 ios_glass_bg sysui_glass_speed sysui_glass_qs_btn sysui_glass_text"

lookup() {
    # $1 = target package, $2 = full resource name
    cmd overlay lookup "$1" "$2" 2>/dev/null | tr 'A-Z' 'a-z'
}

check_value() {
    _name=$1; _target=$2; _res=$3; _want=$4
    _want=$(printf '%s' "$_want" | tr 'A-Z' 'a-z'); _want=${_want#0x}
    _cur=$(lookup "$_target" "$_res")
    case "$_cur" in
        *"$_want"*) echo "OK   $_name = $_cur" ;;
        *) echo "FAIL $_name expected *$_want got $_cur"; return 1 ;;
    esac
}

echo "=== SmoothROM overlay ownership audit ==="
FAIL=0

# Exactly one enabled entry per fabricated overlay name.
for n in $EXPECTED_NAMES; do
    count=$(cmd overlay list 2>/dev/null | grep -c "^\[x\] com.android.shell:$n$" || echo 0)
    [ "$count" -eq 1 ] && echo "OK   $n enabled once" \
        || { echo "FAIL $n enabled $count times"; FAIL=1; }
    frro=0
    for f in /data/resource-cache/com.android.shell-"$n"-*; do
        [ -f "$f" ] && frro=$((frro + 1))
    done
    [ "$frro" -eq 1 ] && echo "OK   $n has 1 frro" \
        || { echo "FAIL $n has $frro frro files"; FAIL=1; }
done

# Owners and exact ARGB values (commit 6bf8836 polish).
S=com.android.systemui
check_value ios_glass_clock   $S $S:color/status_bar_clock_color                        ffeaf6ff || FAIL=1
check_value ios_glass_shade   $S $S:color/shade_scrim_background_dark                  eb1a2433 || FAIL=1
check_value ios_glass_surface $S $S:color/settingslib_materialColorSurfaceContainerHighest f52a3b52 || FAIL=1
check_value ios_glass_navbar  $S $S:color/navigation_bar_home_handle_dark_color        ffeaf6ff || FAIL=1
check_value ios_glass_notification $S $S:color/notification_legacy_background_color     f51a2433 || FAIL=1
check_value sysui_glass_speed $S $S:color/connected_network_primary_color               ff0a84ff || FAIL=1
check_value sysui_glass_qs_btn $S $S:color/qs_dialog_btn_filled_background             f50a84ff || FAIL=1
check_value sysui_glass_text  $S $S:color/notification_primary_text_color               fff6faff || FAIL=1
check_value ios_glass_accent   android android:color/system_accent1_100                 ffa6d5ff || FAIL=1
check_value ios_glass_accent2  android android:color/system_accent1_200                 ff6db3f2 || FAIL=1
check_value ios_glass_accent3  android android:color/system_accent1_500                 ff0a84ff || FAIL=1

# Wallpaper override guard.
THEME=$(settings get secure theme_customization_overlay_packages 2>/dev/null || echo "")
case "$THEME" in
    '{}') echo "OK   wallpaper color source cleared" ;;
    *) echo "FAIL wallpaper color source: $THEME"; FAIL=1 ;;
esac
for d in neutral accent dynamic; do
    if cmd overlay list 2>/dev/null | grep -q "^\[ \] com.android.systemui:$d$"; then
        echo "OK   dynamic overlay $d disabled"
    else
        echo "FAIL dynamic overlay $d not disabled"; FAIL=1
    fi
done

[ "$FAIL" -eq 0 ] && echo "AUDIT PASS - no duplicate or overlapping overlays" \
    || echo "AUDIT FAIL - see lines above"
exit "$FAIL"
