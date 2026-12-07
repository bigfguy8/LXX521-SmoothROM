#!/system/bin/sh
# Manual font staging helper (opt-in). Run from a root shell:
#   sh /data/adb/modules/smoothrom300-allinone/install-fonts.sh
# Requires BOTH the font files and a matching fonts.xml in assets/fonts/.
set -u
MODDIR=${0%/*}
SRC="$MODDIR/assets/fonts"
DST="$MODDIR/system/fonts"
if ! ls "$SRC"/*.ttf >/dev/null 2>&1; then
    echo "No .ttf files in $SRC - copy your fonts there first."
    exit 1
fi
if [ ! -f "$SRC/fonts.xml" ]; then
    echo "REFUSING: $SRC/fonts.xml is required."
    echo "Overriding system fonts without a matching fonts.xml can prevent boot."
    echo "Provide a fonts.xml taken from YOUR firmware and edited for your fonts."
    exit 1
fi
mkdir -p "$DST" || exit 1
cp -f "$SRC"/*.ttf "$DST"/ 2>/dev/null || true
cp -f "$SRC/fonts.xml" "$DST/fonts.xml" 2>/dev/null || true
echo "Fonts staged in $DST."
echo "Reboot to apply. To revert: rm -rf $DST && reboot."
