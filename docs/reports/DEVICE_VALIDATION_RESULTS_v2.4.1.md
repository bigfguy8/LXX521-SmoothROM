# SmoothROM v2.4.1 — Device Validation Results

**Validation date:** 2026-12-06  
**Device:** LAVA LXX521 (MT6878), Android 15 / SDK 35  
**Firmware:** `LAVA_LXX521_SW_V13_HW_V1.0_20260811` (security patch 2026-08-05)  
**Root:** KernelSU-Next v3.4.2, SELinux enforcing  
**Tested artifact:** `LXX521_SmoothROM_v2.4.1_ALL_IN_ONE_KSU.zip`  
**Artifact SHA-256:** `db3b5f20fee8e28117914daa47454ab2350beceb364333ca50482611744beec5`  
**Code under test:** branch `v2.4.1-device-validation`, commits `952e105` → `9cd13d0`

> This report separates what was **verified over ADB on the physical device**
> from what was **not performed**. Nothing here is inferred from SDK guards or
> host mocks.

---

## 1. Result summary

| Area | Status | Evidence |
|---|---|---|
| Device / build detection | **PASS** | Model, platform, SDK 35, ABI, build ID recorded |
| Root / KernelSU access | **PASS** | `su -c id` → uid=0, context `u:r:ksu:s0` |
| Read-only audit | **PASS** | `DEVICE_AUDIT_v2.4.1.txt` |
| Resource compatibility | **PASS (partial coverage)** | 51 defined; 29 resolve on this firmware; 22 absent and skipped |
| Installer (`ksud module install`) | **PASS** | Installed and staged, `versionCode=2410` |
| Overlay activation | **PASS** | 29 `srom240_*` overlays enabled |
| Effective colour values | **PASS** | 28/29 via `cmd overlay lookup`, 1 via idmap mapping |
| `disabled.conf` pack opt-out | **PASS** | battery pack 29 → 24 → 29 |
| Media sync (wallpapers/tones) | **PASS** | 6 wallpapers, 5 tones on shared storage |
| Live screenshots | **PASS** | 9 genuine screenshots captured (local only) |
| Short stability soak | **PASS with observation** | No crashes/reboots; SystemUI PSS rose during repeated re-application |
| On-device uninstall / rollback | **NOT PERFORMED** | Host lifecycle test only; would remove the approved install |
| Reboot activation (`/system` media, boot animation) | **NOT PERFORMED** | Reboot intentionally not performed |
| Android 16 / SDK 36 | **NOT APPLICABLE** | Device is SDK 35 |
| Long-term battery / thermal soak | **NOT PERFORMED** | Observation window was minutes, not hours |

**Verdict:** v2.4.1 installs and renders its palette on the real LXX521. Coverage
is partial by design on this firmware (29 of 51 resources exist). The original
release build (`952e105`) would have applied **zero** overlays due to a lookup
syntax bug; that is fixed in `9cd13d0`.

---

## 2. Environment

| Item | Value |
|---|---|
| Model | LAVA LXX521 |
| Product / device | `LXX521` / `LXX521` |
| Platform | `mt6878` |
| Android release | 15 |
| SDK / first API | 35 / 35 |
| CPU ABI | `arm64-v8a` |
| Build ID | `AP3A.240905.015.A2` |
| Display build | `LAVA_LXX521_SW_V13_HW_V1.0_20260811` |
| Display | 1080×2400 @ 480 dpi |
| Kernel | `6.1.115-android14-11-g6b18f0b574ab-ab12901745` |
| Root manager | KernelSU-Next v3.4.2 (`com.rifsxd.ksunext`) |
| SELinux | Enforcing |
| SystemUI | `com.android.systemui` @ `/system_ext/priv-app/MtkSystemUI`, versionName 15 / versionCode 35 |
| Storage | 107 GB total, ~78 GB free |
| Battery at test | 78%, charging, 35.0 °C |

Preexisting modules: `smoothrom-lxx521` v2.2.2, `rezygisk`, `tricky_store`,
`zygisk_lsposed`, plus `ios-glass-overlay` and `systemui-liquid-glass` already
marked for removal.

---

## 3. Critical defect found on-device

Build `952e105` probed firmware resources with:

```sh
cmd overlay lookup com.android.systemui color/status_bar_clock_color
```

This Android 15 `MtkSystemUI` rejects with
`Error: bad resource name, doesn't match package:type/name`. Because the
library treated a failed probe as “resource absent”, **every overlay would have
been skipped** and the module would install as a silent no-op.

Correct form on this firmware:

```sh
cmd overlay lookup com.android.systemui com.android.systemui:color/status_bar_clock_color
```

The fix in `9cd13d0` qualifies the resource name in both the existence probe and
the idempotency check, and uses distinct internal variables so the caller’s
values are not clobbered under `set -u`. The host mock was updated to mirror the
real Android 15 rule, and the expected overlay count is now derived from
`lib/srom_lib.sh` instead of being hard-coded.

While inspecting `MtkSystemUI.apk` (65.8 MB, `resources.arsc` 7.7 MB), 15
additional colour resources that exist on this firmware were added as
fallbacks, taking the library from 36 to **51 overlays**.

---

## 4. Resource compatibility on this firmware

Every one of the 51 definitions was looked up on the device before install.

| Pack | Defined | Active on LXX521 | Skipped (absent) |
|---|---|---|---|
| systemui | 14 | 14 | 0 |
| lockscreen | 13 | 4 | 9 |
| statusbar | 5 | 2 | 3 |
| controlcenter | 8 | 4 | 4 |
| battery | 11 | 5 | 6 |
| **total** | **51** | **29** | **22** |

### Absent resources (safely skipped)

These AOSP-portable names do not exist in this `MtkSystemUI` build. The pack
logic logs each as `skip … (absent on this firmware)` and continues:

`keyguard_clock_color`, `keyguard_clock_digital_color`,
`keyguard_clock_analog_color`, `keyguard_pin_color`,
`keyguard_pattern_color`, `keyguard_lock_icon_color`,
`keyguard_affordance_icon_color`, `lockscreen_shortcut_icon_color`,
`wallpaper_lock_hint_text_color`, `status_bar_icon_color`,
`status_bar_notification_icon_color`, `status_bar_background`,
`qs_tile_background`, `qs_tile_active_icon`, `shade_background`,
`qs_header_clock_color`, `battery_icon_color`, `battery_text_color`,
`battery_charging_color`, `charging_animation_color`,
`charging_animation_background_color`, `battery_level_text_color`.

**Consequence:** lock-screen clock/PIN/pattern colours, QS tile background,
status-bar icon colour, and the AOSP battery icon/text colours are **not**
themed on this firmware. The 15 MTK fallbacks restore partial coverage
(lock-screen shadow/bouncer/avatar, status-bar network speed, volume panel,
QS button text, and five MTK battery colours).

Full pre-install matrix: `device-artifacts/v2.4.1/resource_matrix_preinstall.tsv`.
Full audit: `DEVICE_AUDIT_v2.4.1.txt`.

---

## 5. Installation (approved, no reboot)

The user approved installation with no automatic reboot. The ZIP was verified
on-device before install (SHA-256 matched), then installed with KernelSU-Next:

```sh
ksud module install /data/local/tmp/srom241.zip
```

Result:

- Module staged at `/data/adb/modules_update/smoothrom240-allinone`
- `/data/adb/modules/smoothrom240-allinone` created with `update` marker
- `module.prop`: `version=v2.4.1`, `versionCode=2410`
- Installer scheduled removal of `ios-glass-overlay` and
  `systemui-liquid-glass`, and warned (did not remove) `smoothrom-lxx521`

Because a reboot was withheld, the service was executed directly from the
staging directory to apply overlays immediately:

```sh
su -c 'sh /data/adb/modules_update/smoothrom240-allinone/service.sh'
```

It exited 0 and re-runs idempotently at boot.

---

## 6. Overlay activation and effective values

- Enabled `srom240_*` overlays: **29** (matches the predicted subset exactly).
- Legacy `ios_glass_*` / `sysui_glass_*` overlays: **0 enabled** after the
  service (they were disabled, avoiding a conflict with the legacy modules).
- Framework overlays resolve correctly, e.g.:
  - `android:color/system_background_dark` → `#ff0e1520`
  - `android:color/system_neutral1_900` → `#ff1a2433`
  - `android:color/system_accent1_500` → `#ff0a84ff`
- 28 of 29 active overlays return their exact target value via
  `cmd overlay lookup`.
- `srom240_cc_text` targets `notification_primary_text_color`; `cmd overlay
  lookup` reports it unresolved after the theme switch, but
  `cmd overlay dump` shows the idmap is valid:
  `0x7f060431 -> color 0xfff6faff (color/notification_primary_text_color)`.
  Classified as **applied / lookup quirk**, not a failure.

### `disabled.conf` opt-out (on-device)

```text
before:            29 enabled
echo battery  ->   24 enabled  (all 5 battery overlays disabled)
remove file   ->   29 enabled
```

This confirms the per-pack opt-out works on the real device, not just in tests.

### Media sync

The service copied **6 wallpapers** to
`/sdcard/Pictures/SmoothROM/Wallpapers/` and **5 tones** (1 ringtone,
3 notifications, 1 alarm) to shared storage. Because no reboot occurred, the
`/system/media` copies (including the boot animation) are staged but not yet
mounted.

---

## 7. Visual verification (genuine screenshots)

Screenshots were captured with `adb exec-out screencap -p` on the running
device. They are retained **locally only** under
`device-artifacts/v2.4.1/screenshots/` (git-ignored) because they contain the
carrier name and personal notifications; they are not published.

| File | Surface | Observed |
|---|---|---|
| `01_home_light.png` | Home | Light status-bar clock, iOS-blue wallpaper tint, blue accents |
| `02_notifications.png` | Notification shade | Dark translucent cards, iOS-blue active tiles |
| `03_quick_settings.png` | QS + brightness slider | Navy panel, light-blue active tiles, blue brightness pill |
| `04_volume_panel.png` | Volume panel | Dark rounded panel, blue accent track |
| `05_battery.png` | Battery settings | Navy background, blue toggles/percentage |
| `06_lockscreen.png` | Lock screen | Light-blue clock/shadow consistent with palette |
| `07_home_dark.png` | Home (dark) | Launcher wallpaper unchanged; SystemUI surfaces switch |
| `08_quick_settings_dark.png` | QS (dark) | Navy `#1a2433` panel, light-blue tiles |
| `09_home_light_restored.png` | Home after restore | Light mode restored, palette intact |

**Visual findings**

- The palette is clearly applied: active QS tiles render near
  `system_accent1_100` (`#a6d5ff`), panels near `system_neutral1_900`
  (`#1a2433`), and the volume/battery accents are iOS blue.
- `status_bar_clock_color` is forced to light `#f2f7ff`; on a light wallpaper
  this is readable but low-contrast. Worth a follow-up (adaptive clock colour
  is not possible via a static overlay).
- Dark mode does not change the launcher wallpaper (stock behaviour), so
  “dark/light” differences are confined to SystemUI and settings surfaces.
- Lock-screen clock/PIN colours could not be themed because those resources are
  absent on this firmware (see §4).

---

## 8. Stability (short soak, no reboot)

| Metric | Before install | After install (~12 min) |
|---|---|---|
| Kernel uptime | 16 h 52 m | 17 h 18 m (no reboot) |
| SystemUI PID | — | 24595 |
| SystemUI PSS | 187 MB | 308 MB |
| SystemUI RSS | 239 MB | 344 MB |
| Free RAM | 169 MB | 113 MB |
| Crash buffer (FATAL/AndroidRuntime) | 0 | 0 |
| Battery | 78%, 35.0 °C | 78%, 35.0 °C |

Observations:

- No boot loop, no SystemUI crash, no fatal entries.
- SystemUI PSS grew during the session. The service was run several times
  (initial apply, `disabled.conf` test ×2, restore), each ending in a SystemUI
  restart, so part of the growth is transient/cached. This is **not** proof of a
  leak; a multi-hour soak is required to distinguish cache from a leak.
- Load average was high (~17) but the device was also background-optimising
  apps; no user-visible lag was captured.
- Reboot was intentionally not performed, so `/system` media and boot animation
  remain unverified.

---

## 9. Not performed / limitations

- **Reboot activation** of KernelSU’s `/system` mount (wallpapers, boot
  animation). Overlays were applied by running the service manually.
- **On-device uninstall and rollback.** Only host-side lifecycle tests exercised
  uninstall/rollback; running it on-device would remove the install the user
  just approved.
- **Android 16 / SDK 36.** The device is SDK 35; the `--user 0` code path is
  untested on a real SDK 36 build.
- **Secure lock screen (PIN/pattern) styling.** No secure lock was configured;
  the lock screen was dismissed without credentials.
- **Third-party launchers, icon packs, font installer, custom boot animation
  rendering.**
- **Long-duration battery/thermal drain** and multi-hour memory soak.
- **Charging animation timing** (resource absent on this firmware anyway).

---

## 10. Backup and rollback

A read-only snapshot was taken **before** install at
`/sdcard/SmoothROM_backup/2026-12-06_v241_pre/`:

- `overlay_list_before.txt` and `overlay_list_root_before.txt`
- `settings_before.txt` (`theme_customization_overlay_packages={}`,
  `navigation_mode=2`)
- `modules_before.txt`
- `device_info.txt`

Rollback options, in order of preference:

1. KernelSU manager → uninstall **SmoothROM v2.4.1 ALL-IN-ONE**. The module’s
   `uninstall.sh` disables only its own packs and restores the theme setting;
   copied wallpapers/tones are intentionally kept.
2. CLI: `su -c 'ksud module uninstall smoothrom240-allinone'` then reboot.
3. Re-enable the pre-install legacy overlays from
   `overlay_list_before.txt` if the old visual modules are reinstalled.
4. v2.2.4 rollback ZIP is retained at
   `modules/all-in-one/LXX521_SmoothROM_v2.2.4_ALL_IN_ONE_KSU.zip`.

The rollback path is verified host-side (lifecycle test) and the uninstall hook
is present in the installed ZIP; it was **not executed on the device**.

---

## 11. Privacy

- The device serial is known but **omitted** from this report and the audit.
- IMEI, phone number, Wi-Fi/BT MACs and account identifiers were not collected.
- Screenshots contain the carrier name and personal notifications, so they are
  kept local (git-ignored) and not embedded here.

---

## 12. Reproduction

```sh
# 1. Verify artifact
sha256sum -c SHA256SUMS.txt

# 2. Read-only audit
adb shell 'getprop ro.build.display.id'
adb shell 'su -c id'
adb shell 'cmd overlay list'
adb shell 'cmd overlay lookup com.android.systemui com.android.systemui:color/status_bar_clock_color'

# 3. Install (explicit approval required)
adb push LXX521_SmoothROM_v2.4.1_ALL_IN_ONE_KSU.zip /data/local/tmp/srom241.zip
adb shell 'su -c "/data/adb/ksud module install /data/local/tmp/srom241.zip"'

# 4. Apply without reboot
adb shell 'su -c "sh /data/adb/modules_update/smoothrom240-allinone/service.sh"'

# 5. Verify
adb shell 'cmd overlay list | grep srom240'
```

---

## Appendix A — Active overlay verification

| Overlay | Target | Intended | Effective | Result |
|---|---|---|---|---|
| `srom240_sysui_clock` | `com.android.systemui:color/status_bar_clock_color` | `#fff2f7ff` | #fff2f7ff | MATCH |
| `srom240_sysui_shade` | `com.android.systemui:color/shade_scrim_background_dark` | `#e61a2433` | #e61a2433 | MATCH |
| `srom240_sysui_surface` | `com.android.systemui:color/settingslib_materialColorSurfaceContainerHighest` | `#f02a3b52` | #f02a3b52 | MATCH |
| `srom240_sysui_navbar` | `com.android.systemui:color/navigation_bar_home_handle_dark_color` | `#fff2f7ff` | #fff2f7ff | MATCH |
| `srom240_sysui_notif` | `com.android.systemui:color/notification_legacy_background_color` | `#f01a2433` | #f01a2433 | MATCH |
| `srom240_fw_neutral900` | `android:color/system_neutral1_900` | `#ff1a2433` | #ff1a2433 | MATCH |
| `srom240_fw_accent100` | `android:color/system_accent1_100` | `#ffa6d5ff` | #ffa6d5ff | MATCH |
| `srom240_fw_accent200` | `android:color/system_accent1_200` | `#ff6db3f2` | #ff6db3f2 | MATCH |
| `srom240_fw_accent300` | `android:color/system_accent1_300` | `#ff4aa3ff` | #ff4aa3ff | MATCH |
| `srom240_fw_accent500` | `android:color/system_accent1_500` | `#ff0a84ff` | #ff0a84ff | MATCH |
| `srom240_fw_bgdark` | `android:color/system_background_dark` | `#ff0e1520` | #ff0e1520 | MATCH |
| `srom240_sysui_navicon` | `com.android.systemui:color/navigation_bar_icon_color` | `#fff2f7ff` | #fff2f7ff | MATCH |
| `srom240_sysui_themeicon` | `com.android.systemui:color/themed_icon_color` | `#ff0a84ff` | #ff0a84ff | MATCH |
| `srom240_sysui_themeiconbg` | `com.android.systemui:color/themed_icon_background_color` | `#ff0e1520` | #ff0e1520 | MATCH |
| `srom240_lock_shadow` | `com.android.systemui:color/keyguard_shadow_color` | `#b3000000` | #b3000000 | MATCH |
| `srom240_lock_uswitch` | `com.android.systemui:color/keyguard_user_switcher_background_gradient_color` | `#b31a2433` | #b31a2433 | MATCH |
| `srom240_lock_bouncer` | `com.android.systemui:color/bouncer_password_focus_color` | `#ff0a84ff` | #ff0a84ff | MATCH |
| `srom240_lock_avatar` | `com.android.systemui:color/kg_user_switcher_avatar_icon_color` | `#fff2f7ff` | #fff2f7ff | MATCH |
| `srom240_sb_net` | `com.android.systemui:color/connected_network_primary_color` | `#ff0a84ff` | #ff0a84ff | MATCH |
| `srom240_sb_speed` | `com.android.systemui:color/status_bar_network_speed_color` | `#fff2f7ff` | #fff2f7ff | MATCH |
| `srom240_cc_qsbtn` | `com.android.systemui:color/qs_dialog_btn_filled_background` | `#ff0a84ff` | #ff0a84ff | MATCH |
| `srom240_cc_text` | `com.android.systemui:color/notification_primary_text_color` | `#fff6faff` | error: failed to get the resource com.android.systemui:color/notification_primary_text_color | DIFF |
| `srom240_cc_volbg` | `com.android.systemui:color/volume_dialog_background_color` | `#e61a2433` | #e61a2433 | MATCH |
| `srom240_cc_qstext` | `com.android.systemui:color/qs_dialog_btn_filled_text_color` | `#fff2f7ff` | #fff2f7ff | MATCH |
| `srom240_bat_bvcharge` | `com.android.systemui:color/bv_battery_charging_color` | `#ff30d158` | #ff30d158 | MATCH |
| `srom240_bat_bvlow` | `com.android.systemui:color/bv_battery_low_color` | `#ffff9f0a` | #ffff9f0a | MATCH |
| `srom240_bat_bvsave` | `com.android.systemui:color/bv_battery_save_color` | `#ff30d158` | #ff30d158 | MATCH |
| `srom240_bat_bvwarn` | `com.android.systemui:color/bv_battery_warning_color` | `#ffff3b30` | #ffff3b30 | MATCH |
| `srom240_bat_saver` | `com.android.systemui:color/batterymeter_saver_color` | `#ff30d158` | #ff30d158 | MATCH |

`MATCH` = `cmd overlay lookup` returned the intended ARGB value. The single
`DIFF` is the `notification_primary_text_color` lookup quirk described in §6;
its idmap mapping is valid.

---

## Appendix B — Artifacts

| Path | Contents |
|---|---|
| `DEVICE_AUDIT_v2.4.1.txt` | Redacted read-only audit and 51-row matrix |
| `device-artifacts/v2.4.1/screenshots/` | 9 genuine device screenshots (local, not published) |
| `device-artifacts/v2.4.1/resource_matrix_preinstall.tsv` | 51-row EXISTS/ABSENT matrix |
| `device-artifacts/v2.4.1/active_overlay_verification.tsv` | 29-row effective-value verification |
| `archive/v2.4.1-build952e105/` | Preserved original 952e105 ZIPs and checksums |
| `SHA256SUMS_v2.4.1_build952e105.txt` | Original build checksums |

