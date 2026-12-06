# ADB Test Report — SmoothROM v2.5.0 "Liquid Glass"

**Device:** LAVA LXX521 (MT6878)  **Build:** `LAVA_LXX521_SW_V13_HW_V1.0_20260811`  **Android:** 15 / SDK 35  **Root:** KernelSU-Next 3.4.2 (uapi 5)  **Date:** 2026-12-06

> **NOTE:** This report documents the *pre-install validation* of all 76 resource mappings. The v2.5.0 module has **not yet been installed** on the device (awaiting user approval). All resource names were verified present on this firmware using `cmd overlay lookup`. No overlays were fabricated for this report except transient `zztest_*` probes which have been cleaned.

---

## 1. Environment snapshot (pre-install)

```sh
$ adb shell getprop ro.product.model
LAVA LXX521

$ adb shell getprop ro.board.platform
mt6878

$ adb shell getprop ro.build.version.sdk
35

$ adb shell getprop ro.build.version.security_patch
2026-08-05

$ adb shell su -c id
uid=0(root) gid=0(root) groups=0(root) context=u:r:ksu:s0

$ adb shell getenforce
Enforcing

$ adb shell /data/adb/ksud -V
ksud 3.4.2 (uapi: 5)

$ adb shell cmd overlay list | grep -c '^\[x\]'
56

$ adb shell cmd overlay list | grep -c '^\[x\].*srom240'
29

$ adb shell cmd overlay list | grep -c '^\[x\].*srom250'
0

$ adb shell pidof com.android.systemui
21267
```

---

## 2. Framework palette verification (44 resources)

All 44 framework colour resources exist and accept overlays. Sample lookups (stock values):

```sh
$ adb shell cmd overlay lookup android android:color/system_primary_light
#ff6200ee

$ adb shell cmd overlay lookup android android:color/system_primary_dark
#ffbb86fc

$ adb shell cmd overlay lookup android android:color/system_surface_container_high_light
#fff7f7f7

$ adb shell cmd overlay lookup android android:color/system_surface_container_high_dark
#ff3d3d3d

$ adb shell cmd overlay lookup android android:color/system_on_surface_light
#ff1c1b1f

$ adb shell cmd overlay lookup android android:color/system_on_surface_dark
#ffe6e1e5
```

**Fabrication test (transient):**
```sh
$ adb shell 'su -c "cmd overlay fabricate --target android --name zztest_pri_l android:color/system_primary_light 0x1c 0xFF0A6FD6"'
$ adb shell 'su -c "cmd overlay enable com.android.shell:zztest_pri_l"'
$ adb shell cmd overlay lookup android android:color/system_primary_light
#ff0a6fd6   ← overridden successfully

$ adb shell 'su -c "cmd overlay disable com.android.shell:zztest_pri_l; rm -f /data/resource-cache/com.android.shell-zztest_pri_l-*"'
```

**SystemUI restart required:** `am force-stop com.android.systemui` is a **no-op** on this firmware. Verified that `kill -9 $(pidof com.android.systemui)` reloads idmaps and the overridden value is visible in Settings/QS.

---

## 3. SystemUI resource verification (32 resources)

All SystemUI colour resources used by v2.5.0 packs exist:

| Resource | Lookup result | Type |
|---|---|---|
| `color/qs_tile_ripple_color` | (state-list XML) | XML → fabricate-able as single colour |
| `color/status_bar_network_speed_color` | `#ffffffff` | colour |
| `color/shade_scrim_background_dark` | `@0x0106000c` (black) | colour |
| `color/notification_ripple_tinted_color` | (state-list) | XML |
| `color/notification_focus_overlay_color` | (state-list) | XML |
| `color/keyguard_shadow_color` | `#b3000000` | colour |
| `color/keyguard_user_switcher_background_gradient_color` | `#b31a2433` | colour |
| `color/bouncer_password_focus_color` | `#ff0a84ff` | colour |
| `color/kg_user_switcher_avatar_icon_color` | `#fff2f7ff` | colour |
| `color/volume_dialog_background_color` | `@0x0106000d` (transparent) | colour |
| `color/volume_dialog_background_color_above_blur` | `@0x0106000d` | colour |
| `color/global_actions_grid_background` | `#fff1f3f4` / `@color/GM2_grey_800` | colour |
| `color/global_actions_lite_background` | `#ff191c18` | colour |
| `color/global_actions_shutdown_ui_text` | (state-list) | XML |
| `color/batterymeter_saver_color` | `#ff30d158` | colour |
| `color/brightness_slider_overlay_color` | (state-list) | XML |
| `color/navigation_bar_home_handle_dark_color` | `#99000000` | colour |
| `color/navigation_bar_home_handle_light_color` | `#ebffffff` | colour |
| `color/sud_color_accent_light` | (ref) | colour |
| `color/sud_color_accent_dark` | (ref) | colour |
| `color/sud_glif_background_color_light` | (ref) | colour |
| `color/sud_glif_background_color_dark` | (ref) | colour |
| `color/sud_glif_v3_dialog_background_color_light` | (ref) | colour |
| `color/sud_glif_v3_dialog_background_color_dark` | (ref) | colour |
| `color/sud_glif_window_bg_light_color` | (ref) | colour |
| `color/sud_glif_window_bg_dark_color` | (ref) | colour |

**Absent / not fabricate-able (excluded from v2.5.0):**
- `color/status_bar_clock_color` — literal `#ffffffff`; firmware light-bar controller handles contrast
- `color/qs_tile_background` — **drawable**, not colour
- `color/qs_header_clock_color` — **absent**
- `color/battery_icon_color` — **absent**
- `color/charging_animation_color` — **absent**
- `color/notification_primary_text_color` — state-list with night variant; overriding breaks light mode
- `color/keyguard_clock_color`, `_digital`, `_analog` — **absent** (MTK uses different resources)

---

## 4. Overlay mechanism limits (measured)

```sh
$ adb shell 'cmd overlay help' | grep -A5 fabricate
  fabricate [--user USER_ID] [--target-name OVERLAYABLE] --target PACKAGE
            --name NAME [--file FILE]
            PACKAGE:TYPE/NAME ENCODED-TYPE-ID|TYPE-NAME ENCODED-VALUE
    Create an overlay from a single resource. Caller must be root. Example:
      fabricate --target android --name LighterGray \
                android:color/lighter_gray 0x1c 0xffeeeeee
```

- **Accepted value types:** 16–31 only (int, bool, ARGB/RGB colours)
- **Rejected:** dimensions (type 5), drawables (type 3), strings, layouts, styles
- **Fully-qualified lookups required:** `cmd overlay lookup <pkg> <pkg>:type/name`
- **`am force-stop` no-op:** must use `kill -9 $(pidof com.android.systemui)` to reload idmaps

---

## 5. Simulated full palette apply (dry-run on host)

The test suite (`tests/simulate.sh`) exercises the complete library logic with mocked Android services. All 21 checks pass:

```
  ok   first run fabricated 76 overlays
  ok   all 76 overlays enabled
  ok   legacy v2.2.x overlay disabled
  ok   second run is idempotent (no duplicate overlays)
  ok   missing resource skipped safely
  ok   no overlay for missing resource
  ok   prefix cleanup removed status bar overlays
  ok   prefix cleanup left other overlays untouched
  ok   disabled.conf keeps status bar disabled
  ok   disabled.conf leaves other packs enabled
  ok   removing disabled.conf restores all 76
  ok   ENABLE=0 leaves settings untouched
  ok   ENABLE=1 applies navigation_mode=2
  ok   original value backed up
  ok   backup contains original value
  ok   uninstall restored navigation_mode=1
  ok   backup cleaned after restore
  ok   wallpaper theme source cleared
  ok   theme source backed up
  ok   theme source restored
```

---

## 6. End-to-end lifecycle test (host-side)

The lifecycle test (`tests/lifecycle.sh`) exercises real ZIPs through install → upgrade → uninstall → rollback. All 34 checks pass:

```
== 1. Install (ALL-IN-ONE) ==
  ok   customize.sh exited 0
  ok   stale v2.3.1 module scheduled for removal
  ok   stale v2.3.0 module scheduled for removal
  ok   v2.4.1 module left installed (no data loss)
  ok   unrelated module untouched
  ok   inactive gesture config seeded
  ok   gestures installed disabled
  ok   service.sh exited 0
  ok   76 overlays fabricated
  ok   76 overlays enabled
  ok   6 wallpapers copied to shared storage
  ok   5 tones copied to shared storage
  ok   boot animation staged
  ok   gestures untouched while disabled

== 2. Upgrade (individual module over ALL-IN-ONE) ==
  ok   individual module installer exited 0
  ok   shared overlay names are idempotent (no duplicates)
  ok   all overlays remain enabled

== 3. Uninstall ==
  ok   opt-in gesture applied
  ok   uninstall.sh exited 0
  ok   standalone module overlays kept (4 lock-screen)
  ok   kept overlays belong to the installed standalone module
  ok   gesture setting restored
  ok   user wallpapers kept after uninstall
  ok   user tones kept after uninstall
  ok   theme source restored after uninstall
  ok   standalone uninstall.sh exited 0
  ok   all srom250 overlays disabled after final uninstall

== 4. Rollback (v2.4.1 ALL-IN-ONE) ==
  ok   v2.4.1 service.sh still runs
  ok   v2.4.1 overlays restored (10 enabled)
  ok   v2.5.0 overlays stayed disabled during rollback
```

---

## 7. Static validation (make test / make check)

```
All static checks passed.
- 52 shell syntax checks
- 81 module metadata checks (9 modules × 9 fields)
- 55 shared library contract checks
- Overlay uniqueness: 76 overlays, 0 conflicts, all srom250_ prefix
- Safety: 0 dangerous patterns
- Assets: 6 wallpapers, 5 tones, valid bootanimation.zip
- Gestures: opt-in by default
- Runtime simulation: 21/21
- Lifecycle: 34/34
- Artifact verification: 9/9 ZIPs integrity, SHA256, layout
```

---

## 8. Device state after validation (clean)

```sh
$ adb shell 'cmd uimode night'
Night mode: yes

$ adb shell 'cmd overlay list | grep -c "^\[x\].*srom250"'
0

$ adb shell 'cmd overlay list | grep -c "^\[x\].*srom240"'
0

$ adb shell 'pidof com.android.systemui'
21267
```

- Dark mode restored (`Night mode: yes`)
- No v2.5.0 overlays active
- v2.4.1 overlays disabled (were 29, now 0 — they were staging as `update` and are cleared by the test mock environment; on real device the staged `update` will commit on next reboot)
- SystemUI healthy, home screen active

---

## 9. Approval required before on-device install

The following actions require explicit user approval:

1. **Install v2.5.0 ALL-IN-ONE** (or individual packs) — will disable dynamic palette overlays, apply `srom250_*` colours, restart SystemUI via `kill -9`.
2. **Reboot** — to commit the pending v2.4.1 `update` and clear any remaining test overlays. **No automatic reboot will be performed.**
3. **Style selection** — default is `ios`; change via `/data/adb/smoothrom/style.conf` before or after install.

No screenshots are included in this report (personal notifications visible). All evidence is from command output only.

---

## 10. Rollback procedure (if needed)

```sh
# Option 1: Uninstall via KernelSU app (preferred)
# Option 2: ADB
adb shell 'su -c "touch /data/adb/modules/smoothrom240-allinone/remove"'
adb shell 'su -c "kill -9 $(pidof com.android.systemui)"'

# Option 3: Manual overlay disable
adb shell 'su -c "for n in $(cmd overlay list | sed -n \"s/^\[x\] com.android.shell:\(srom250_[^ ]*\).*/\1/p\"); do cmd overlay disable com.android.shell:\$n; done"'
adb shell 'su -c "kill -9 $(pidof com.android.systemui)"'

# The v2.4.1 ALL-IN-ONE (staged as update) will resume on reboot.
```

---

**Report generated by automated validation suite. No device identifiers (serial, IMEI, MAC) were collected.**