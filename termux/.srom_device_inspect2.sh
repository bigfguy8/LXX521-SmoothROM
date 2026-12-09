#!/system/bin/sh
# Read-only inspection of the installed SmoothROM v2.9.0 module and overlays.
set +e

M=/data/adb/modules/smoothrom250-allinone

echo "== installed module tree =="
find "$M" -maxdepth 3 -type f 2>&1 | sort

echo "== installed module text files =="
for f in "$M/module.prop" "$M/customize.sh" "$M/service.sh" "$M/uninstall.sh" "$M/system/bin/srom_lib.sh"; do
    [ -f "$f" ] || continue
    echo "--- $f"
    sed -n '1,240p' "$f"
done

echo "== state references =="
grep -RInE "srom2[0-9]{2}|SROM_STATE|/data/adb|backup|theme_customization|navigation_mode|fabricate|0x05|dimension" \
    "$M" --include='*.sh' --include='*.prop' 2>&1 | head -200

echo "== state directories =="
find /data/adb -maxdepth 3 \( -iname '*srom*' -o -iname '*smoothrom*' \) 2>&1 | sort
find /cache -maxdepth 2 \( -iname '*srom*' -o -iname '*smoothrom*' \) 2>&1 | sort

echo "== overlay prefix counts =="
cmd overlay list 2>&1 | awk '
    /^\[x\]/ { state="enabled" }
    /^---/   { state="disabled" }
    /^\[ \]/ { state="disabled" }
    /^com\.android\.shell:srom/ || /^--- com\.android\.shell:srom/ || /^\[x\] com\.android\.shell:srom/ {
        line=$0
        sub(/^\[x\] /,"",line); sub(/^--- /,"",line)
        split(line,a,"_"); p=a[1] "_" a[2]
        key=p " " state
        n[key]++
    }
    END { for (k in n) print k, n[k] }
' | sort

echo "== enabled/disabled srom overlays sample =="
cmd overlay list 2>&1 | grep -E 'srom2[0-9]{2}_' | head -40
printf 'enabled srom count: '
cmd overlay list 2>&1 | grep -c '^\[x\] com.android.shell:srom'
printf 'disabled srom count: '
cmd overlay list 2>&1 | grep -cE '^(---|\[ \]) com.android.shell:srom'

echo "== nav bar / window metrics =="
dumpsys window 2>&1 | grep -iE 'navigationbar|navigation bar|mStableInsets|mContentInsets|frame=' | head -40

echo "== active theme settings =="
settings get secure navigation_mode
settings get secure theme_customization_overlay_packages
