# SmoothROM v2.4.1 — Package Audit

**Date:** 2026-12-06
**Branch:** `v2.4.1-device-validation`
**Base:** `c0e21d6` (preserved)
**Artifacts audited:** all nine `LXX521_SmoothROM_v2.4.1_*_KSU.zip`

> Host-side audit only. No physical LXX521 was available. Checksums prove file
> integrity, not on-device behaviour.

---

## 1. Integrity and checksum verification

```
sha256sum -c SHA256SUMS.txt
```

Result: **9/9 OK**.

v2.4.0 checksums are preserved separately:

```
sha256sum -c SHA256SUMS_v2.4.0.txt
```

Result: **9/9 OK** (v2.4.0 artifacts untouched).

All nine v2.4.1 ZIPs also pass `zip -T` (no CRC errors).

---

## 2. Package layout

Every package contains `module.prop`, `service.sh`, `customize.sh`,
`uninstall.sh` and `system/bin/srom_lib.sh`. Scripts carry executable bits.

| Package | Files | version | versionCode | Missing required | Size |
|---|---|---|---|---|---|
| `ALL_IN_ONE` | 32 | `v2.4.1` | `2410` | 0 | 1.8 MB |
| `SystemUI_Ultimate` | 7 | `v2.4.1` | `2410` | 0 | 8 KB |
| `iOS_Battery` | 7 | `v2.4.1` | `2410` | 0 | 8 KB |
| `iOS_ControlCenter` | 7 | `v2.4.1` | `2410` | 0 | 8 KB |
| `iOS_Gestures` | 9 | `v2.4.1` | `2410` | 0 | 9 KB |
| `iOS_LockScreen` | 7 | `v2.4.1` | `2410` | 0 | 8 KB |
| `iOS_Sounds_BootAnimation` | 19 | `v2.4.1` | `2410` | 0 | 1.4 MB |
| `iOS_StatusBar` | 7 | `v2.4.1` | `2410` | 0 | 8 KB |
| `iOS_Visual_Assets` | 21 | `v2.4.1` | `2410` | 0 | 374 KB |

Layout checks (`make check`, 116 assertions):

* no absolute paths, no `..`, no `out/`, no `.git`;
* `module.prop` version and versionCode match `VERSION`;
* `service.sh` executable;
* ALL-IN-ONE contains 6 wallpapers, 5 tones, boot animation, gesture sample and
  font installer;
* `SHA256SUMS.txt` covers 9/9 ZIPs.

---

## 3. ALL-IN-ONE contents

| Asset | Count / file |
|---|---|
| Wallpapers | 6 JPEG (1080×2400) |
| Tones | 5 OGG (chime, pop, tick, ringtone, alarm) |
| Boot animation | `system/media/bootanimation.zip` |
| Gesture sample | `assets/gestures.conf.sample` (`ENABLE=0`) |
| Font installer | `install-fonts.sh` + README |
| Icon-pack guide | `assets/icons/README.md` |
| Runtime library | `system/bin/srom_lib.sh` |
| Overlays | 51 `srom240_*` names (29 active on LXX521 SW_V13) |

No `system/framework` or `system/app` payload is present.

---

## 4. Overlay mapping audit

Method: parse every `srom_sysui` / `srom_fw` line in `lib/srom_lib.sh`, build
`(name → package:resource)` and `(package:resource → name)` maps, and fail on
duplicates, invalid colours, or missing `srom240_` prefix.

Result:

* **51 overlays**
* **51 distinct names**
* **51 distinct `package:resource` pairs**
* **0 name conflicts**
* **0 resource conflicts**
* **0 invalid colour literals**
* **0 unnamespaced names**

| Pack | Overlay | Target resource | Value |
|---|---|---|---|
| systemui | `srom240_sysui_clock` | `com.android.systemui:color/status_bar_clock_color` | `0xFFF2F7FF` |
| systemui | `srom240_sysui_shade` | `com.android.systemui:color/shade_scrim_background_dark` | `0xE61A2433` |
| systemui | `srom240_sysui_surface` | `com.android.systemui:color/settingslib_materialColorSurfaceContainerHighest` | `0xF02A3B52` |
| systemui | `srom240_sysui_navbar` | `com.android.systemui:color/navigation_bar_home_handle_dark_color` | `0xFFF2F7FF` |
| systemui | `srom240_sysui_notif` | `com.android.systemui:color/notification_legacy_background_color` | `0xF01A2433` |
| systemui | `srom240_fw_neutral900` | `android:color/system_neutral1_900` | `0xFF1A2433` |
| systemui | `srom240_fw_accent100` | `android:color/system_accent1_100` | `0xFFA6D5FF` |
| systemui | `srom240_fw_accent200` | `android:color/system_accent1_200` | `0xFF6DB3F2` |
| systemui | `srom240_fw_accent300` | `android:color/system_accent1_300` | `0xFF4AA3FF` |
| systemui | `srom240_fw_accent500` | `android:color/system_accent1_500` | `0xFF0A84FF` |
| systemui | `srom240_fw_bgdark` | `android:color/system_background_dark` | `0xFF0E1520` |
| lockscreen | `srom240_lock_clock` | `com.android.systemui:color/keyguard_clock_color` | `0xFFF2F7FF` |
| lockscreen | `srom240_lock_digital` | `com.android.systemui:color/keyguard_clock_digital_color` | `0xFFF2F7FF` |
| lockscreen | `srom240_lock_analog` | `com.android.systemui:color/keyguard_clock_analog_color` | `0xFFF2F7FF` |
| lockscreen | `srom240_lock_pin` | `com.android.systemui:color/keyguard_pin_color` | `0xFF0A84FF` |
| lockscreen | `srom240_lock_pattern` | `com.android.systemui:color/keyguard_pattern_color` | `0xFF4AA3FF` |
| lockscreen | `srom240_lock_lockicon` | `com.android.systemui:color/keyguard_lock_icon_color` | `0xFFF2F7FF` |
| lockscreen | `srom240_lock_afford` | `com.android.systemui:color/keyguard_affordance_icon_color` | `0xFFA6D5FF` |
| lockscreen | `srom240_lock_shortcut` | `com.android.systemui:color/lockscreen_shortcut_icon_color` | `0xFFF2F7FF` |
| lockscreen | `srom240_lock_hint` | `com.android.systemui:color/wallpaper_lock_hint_text_color` | `0xFFA6D5FF` |
| statusbar | `srom240_sb_icon` | `com.android.systemui:color/status_bar_icon_color` | `0xFFF2F7FF` |
| statusbar | `srom240_sb_notif` | `com.android.systemui:color/status_bar_notification_icon_color` | `0xFFF2F7FF` |
| statusbar | `srom240_sb_net` | `com.android.systemui:color/connected_network_primary_color` | `0xFF0A84FF` |
| statusbar | `srom240_sb_bg` | `com.android.systemui:color/status_bar_background` | `0xE01A2433` |
| controlcenter | `srom240_cc_tile` | `com.android.systemui:color/qs_tile_background` | `0xDCA6D5FF` |
| controlcenter | `srom240_cc_tileon` | `com.android.systemui:color/qs_tile_active_icon` | `0xFF0A84FF` |
| controlcenter | `srom240_cc_qsbtn` | `com.android.systemui:color/qs_dialog_btn_filled_background` | `0xFF0A84FF` |
| controlcenter | `srom240_cc_shade` | `com.android.systemui:color/shade_background` | `0xE61A2433` |
| controlcenter | `srom240_cc_text` | `com.android.systemui:color/notification_primary_text_color` | `0xFFF6FAFF` |
| controlcenter | `srom240_cc_header` | `com.android.systemui:color/qs_header_clock_color` | `0xFFF2F7FF` |
| battery | `srom240_bat_icon` | `com.android.systemui:color/battery_icon_color` | `0xFFF2F7FF` |
| battery | `srom240_bat_text` | `com.android.systemui:color/battery_text_color` | `0xFFF2F7FF` |
| battery | `srom240_bat_charge` | `com.android.systemui:color/battery_charging_color` | `0xFF30D158` |
| battery | `srom240_bat_anim` | `com.android.systemui:color/charging_animation_color` | `0xFF0A84FF` |
| battery | `srom240_bat_animbg` | `com.android.systemui:color/charging_animation_background_color` | `0xFF0E1520` |
| battery | `srom240_bat_level` | `com.android.systemui:color/battery_level_text_color` | `0xFFF2F7FF` |

### Pack sizes

| Pack | Overlays |
|---|---|
| systemui | 14 |
| lockscreen | 13 |
| statusbar | 5 |
| controlcenter | 8 |
| battery | 11 |
| **total** | **51** |

---

## 5. Duplicate-installation and conflict checks

| Scenario | Expected | Result (host-side) |
|---|---|---|
| ALL-IN-ONE then individual lock-screen module | 51 overlays, no new names | Pass |
| Second service run | 0 new overlays | Pass |
| Legacy `ios_glass_*` seeded before pack | disabled after pack | Pass |
| Legacy `ios_glass_*` / `sysui_glass_*` present | not counted as `srom240_*` | Pass |
| Missing firmware resource | skipped, no overlay created | Pass |
| `disabled.conf` contains `statusbar` | 46 enabled, statusbar disabled | Pass |
| Remove `disabled.conf` | 51 enabled again | Pass |
| Remove ALL-IN-ONE, standalone lock module installed | 13 lock overlays kept | Pass |
| Remove standalone lock module | 0 enabled | Pass |
| Unrelated module present | `remove` marker never created | Pass |

No two packages fabricate the same overlay name with different values. The
individual modules and the ALL-IN-ONE call the same pack functions, so values
cannot drift between them.

---

## 6. Cross-package consistency

| Check | Result |
|---|---|
| Same library copied into every ZIP | Yes (`lib/srom_lib.sh`) |
| Same overlay names in individual and ALL-IN-ONE | Yes |
| Same palette values | Yes |
| Version string consistent | `v2.4.1` / `2410` in all nine |
| Log file names per module | `smoothrom_v241_<key>.log` |
| Theme restore limited to SystemUI | Yes |
| Gesture restore limited to gesture module | Yes |

---

## 7. Reproduce

```sh
make clean
make build
make test
make check
make sums
sha256sum -c SHA256SUMS.txt
```

See `COMPATIBILITY_REPORT_v2.4.1.md` and
`DEVICE_VALIDATION_CHECKLIST_v2.4.1.md`.
