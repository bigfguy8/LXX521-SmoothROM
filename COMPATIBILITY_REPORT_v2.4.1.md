# SmoothROM v2.4.1 — Compatibility Report

**Device:** Lava Play Ultra 5G — `LXX521` / MediaTek MT6878 (Dimensity 7300)
**Primary target:** Android 15 (SDK 35)
**Preliminary target:** Android 16 (SDK 36+)
**Root:** KernelSU or KernelSU-Next
**Build:** v2.4.1, branch `v2.4.1-device-validation`, based on `c0e21d6`

> **Verification status.** Host-side build, static, simulation and lifecycle
> tests pass (see §12). **No physical LXX521 was available**, so installation,
> visual output, SDK 36 behaviour and boot-animation rendering are **not**
> device-validated. Use `DEVICE_VALIDATION_CHECKLIST_v2.4.1.md` to complete the
> validation and record evidence.

---

## 1. Support matrix

| Platform | Status | Behaviour |
|---|---|---|
| Android 15 / SDK 35 | **Primary** | Default fabricate/enable path |
| Android 16 / SDK 36+ | **Preliminary** | `--user 0` used for fabricate/enable; code path present, not device-tested |
| Android 14 / SDK 34 | Accepted, untested | Installer minimum is SDK 34 |
| Android 13 / SDK 33 or lower | Refused | Installer exits with an SDK message |
| SDK 37+ | Accepted with warning | Treated as untested |

| Root manager | Status |
|---|---|
| KernelSU | Supported module flow (`customize.sh`, `service.sh`, `uninstall.sh`, `module.prop`) |
| KernelSU-Next | Same module contract; not separately device-tested here |
| Magisk | Not a target; scripts use the KernelSU module path |
| Plain `su` without a module manager | Not supported for installation |

The module requires a working `cmd overlay` service. If it is unavailable, the
service logs `overlay service unavailable - skipping` and leaves the device
untouched.

---

## 2. Systemless operation

* Colours are runtime Resource Overlays (`cmd overlay fabricate`).
* No `/system`, `/vendor` or `/product` file is written or remounted.
* EROFS firmware is therefore not modified.
* Wallpapers and tones are copied as **new** files to shared storage.
* The boot animation is the only `/system` payload. It is applied by KernelSU's
  systemless overlay when that feature is active; otherwise it is inert.
* Stock recovery and firmware partitions are never touched.

Guardrails asserted by `make test`: no `mount -o rw`, no `remount`, no
`setenforce`, no `magiskpolicy`, no `resetprop`, no `dd`, no `mkfs`, no
`fastboot`, no writes under `/system`.

---

## 3. Runtime firmware gating (Android 15 / 16)

Firmware resource names vary by build. Before every overlay:

```sh
# Android requires a fully qualified resource name.
cmd overlay lookup <package> <package>:<resource>
```

* **Present** → fabricate with `0x1c` (ARGB8) and enable.
* **Absent** → log `skip <name> (... absent on this firmware)` and continue.
* **Lookup unsupported** → attempt fabricate; failure is logged and is a safe
  no-op.

Therefore a firmware that lacks a resource gets fewer overlays but cannot be
broken by a missing resource. SDK 36 uses `--user 0`; the flag is harmless on
SDK 35.

Expected log fragments:

```
... enabled srom240_sysui_clock (com.android.systemui:color/status_bar_clock_color=0xFFF2F7FF)
... skip srom240_bat_anim (com.android.systemui:color/charging_animation_color absent on this firmware)
... changes applied - restarting com.android.systemui
```

### v2.4.1 resource changes

The 36 v2.4.0 resource names are unchanged and their values were refined for
visual consistency. Physical LXX521 validation additionally surfaced 15
`MtkSystemUI` resources that exist on the shipping firmware under names the
portable set does not use, so v2.4.1 adds those 15 fallbacks. The library now
defines **51 overlays**; each firmware activates whichever subset exists
(LXX521 SW_V13: 29 active, 22 absent-and-skipped).

---

## 4. Complete overlay mapping (51)

Grouped by pack. Every row is runtime-gated; absent resources are skipped.
On the LXX521 shipping build (SW_V13) 29 rows resolve and 22 are absent.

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
| systemui | `srom240_sysui_navicon` | `com.android.systemui:color/navigation_bar_icon_color` | `0xFFF2F7FF` |
| systemui | `srom240_sysui_themeicon` | `com.android.systemui:color/themed_icon_color` | `0xFF0A84FF` |
| systemui | `srom240_sysui_themeiconbg` | `com.android.systemui:color/themed_icon_background_color` | `0xFF0E1520` |
| lockscreen | `srom240_lock_clock` | `com.android.systemui:color/keyguard_clock_color` | `0xFFF2F7FF` |
| lockscreen | `srom240_lock_digital` | `com.android.systemui:color/keyguard_clock_digital_color` | `0xFFF2F7FF` |
| lockscreen | `srom240_lock_analog` | `com.android.systemui:color/keyguard_clock_analog_color` | `0xFFF2F7FF` |
| lockscreen | `srom240_lock_pin` | `com.android.systemui:color/keyguard_pin_color` | `0xFF0A84FF` |
| lockscreen | `srom240_lock_pattern` | `com.android.systemui:color/keyguard_pattern_color` | `0xFF4AA3FF` |
| lockscreen | `srom240_lock_lockicon` | `com.android.systemui:color/keyguard_lock_icon_color` | `0xFFF2F7FF` |
| lockscreen | `srom240_lock_afford` | `com.android.systemui:color/keyguard_affordance_icon_color` | `0xFFA6D5FF` |
| lockscreen | `srom240_lock_shortcut` | `com.android.systemui:color/lockscreen_shortcut_icon_color` | `0xFFF2F7FF` |
| lockscreen | `srom240_lock_hint` | `com.android.systemui:color/wallpaper_lock_hint_text_color` | `0xFFA6D5FF` |
| lockscreen | `srom240_lock_shadow` | `com.android.systemui:color/keyguard_shadow_color` | `0xB3000000` |
| lockscreen | `srom240_lock_uswitch` | `com.android.systemui:color/keyguard_user_switcher_background_gradient_color` | `0xB31A2433` |
| lockscreen | `srom240_lock_bouncer` | `com.android.systemui:color/bouncer_password_focus_color` | `0xFF0A84FF` |
| lockscreen | `srom240_lock_avatar` | `com.android.systemui:color/kg_user_switcher_avatar_icon_color` | `0xFFF2F7FF` |
| statusbar | `srom240_sb_icon` | `com.android.systemui:color/status_bar_icon_color` | `0xFFF2F7FF` |
| statusbar | `srom240_sb_notif` | `com.android.systemui:color/status_bar_notification_icon_color` | `0xFFF2F7FF` |
| statusbar | `srom240_sb_net` | `com.android.systemui:color/connected_network_primary_color` | `0xFF0A84FF` |
| statusbar | `srom240_sb_bg` | `com.android.systemui:color/status_bar_background` | `0xE01A2433` |
| statusbar | `srom240_sb_speed` | `com.android.systemui:color/status_bar_network_speed_color` | `0xFFF2F7FF` |
| controlcenter | `srom240_cc_tile` | `com.android.systemui:color/qs_tile_background` | `0xDCA6D5FF` |
| controlcenter | `srom240_cc_tileon` | `com.android.systemui:color/qs_tile_active_icon` | `0xFF0A84FF` |
| controlcenter | `srom240_cc_qsbtn` | `com.android.systemui:color/qs_dialog_btn_filled_background` | `0xFF0A84FF` |
| controlcenter | `srom240_cc_shade` | `com.android.systemui:color/shade_background` | `0xE61A2433` |
| controlcenter | `srom240_cc_text` | `com.android.systemui:color/notification_primary_text_color` | `0xFFF6FAFF` |
| controlcenter | `srom240_cc_header` | `com.android.systemui:color/qs_header_clock_color` | `0xFFF2F7FF` |
| controlcenter | `srom240_cc_volbg` | `com.android.systemui:color/volume_dialog_background_color` | `0xE61A2433` |
| controlcenter | `srom240_cc_qstext` | `com.android.systemui:color/qs_dialog_btn_filled_text_color` | `0xFFF2F7FF` |
| battery | `srom240_bat_icon` | `com.android.systemui:color/battery_icon_color` | `0xFFF2F7FF` |
| battery | `srom240_bat_text` | `com.android.systemui:color/battery_text_color` | `0xFFF2F7FF` |
| battery | `srom240_bat_charge` | `com.android.systemui:color/battery_charging_color` | `0xFF30D158` |
| battery | `srom240_bat_anim` | `com.android.systemui:color/charging_animation_color` | `0xFF0A84FF` |
| battery | `srom240_bat_animbg` | `com.android.systemui:color/charging_animation_background_color` | `0xFF0E1520` |
| battery | `srom240_bat_level` | `com.android.systemui:color/battery_level_text_color` | `0xFFF2F7FF` |
| battery | `srom240_bat_bvcharge` | `com.android.systemui:color/bv_battery_charging_color` | `0xFF30D158` |
| battery | `srom240_bat_bvlow` | `com.android.systemui:color/bv_battery_low_color` | `0xFFFF9F0A` |
| battery | `srom240_bat_bvsave` | `com.android.systemui:color/bv_battery_save_color` | `0xFF30D158` |
| battery | `srom240_bat_bvwarn` | `com.android.systemui:color/bv_battery_warning_color` | `0xFFFF3B30` |
| battery | `srom240_bat_saver` | `com.android.systemui:color/batterymeter_saver_color` | `0xFF30D158` |

### Pack sizes

| Pack / module | Overlays |
|---|---|
| `systemui` / `smoothrom240-systemui` | 14 |
| `lockscreen` / `smoothrom240-lockscreen` | 13 |
| `statusbar` / `smoothrom240-statusbar` | 5 |
| `controlcenter` / `smoothrom240-controlcenter` | 8 |
| `battery` / `smoothrom240-battery` | 11 |
| `all` / `smoothrom240-allinone` | 51 |
---

## 5. Module coexistence

| Combination | Result |
|---|---|
| ALL-IN-ONE only | 51 overlays (firmware-dependent subset active) |
| One or more individual modules | Sum of their pack sizes |
| Individual modules on top of ALL-IN-ONE | Idempotent: shared overlay names, values compared before fabricate; no duplicates |
| Remove ALL-IN-ONE while individual modules remain | Their overlays stay enabled; the uninstall hook checks `smoothrom240-*` module directories |
| Remove one individual module | Only that pack's overlays are disabled |
| v2.4.0 → v2.4.1 | In-place upgrade; 36 names unchanged, 15 added |
| v2.2.x visual modules present | `ios_glass_*` / `sysui_glass_*` disabled at boot; superseded modules scheduled for removal |
| v2.2.4 `smoothrom-lxx521` present | Overlays neutralised; tuning scripts keep running; installer warns (does not remove) |

### Pack opt-out without uninstalling

Create `/data/adb/smoothrom/disabled.conf` with one pack name per line:
`systemui`, `lockscreen`, `statusbar`, `controlcenter`, `battery`. A listed pack
is skipped and its overlays are disabled on the next service run. Remove the
line and reboot to re-enable. This was added in v2.4.1 and is covered by the
runtime simulation.

---

## 6. Install / upgrade / downgrade / uninstall

### Install

1. Verify `sha256sum -c SHA256SUMS.txt`.
2. Install the ALL-IN-ONE ZIP **or** individual modules in KernelSU.
3. Reboot once.

The installer refuses SDK < 34, warns on SDK 37+, seeds
`gestures.conf` with `ENABLE=0`, and schedules removal only of known-broken or
superseded module ids.

### Upgrade

* v2.4.0 → v2.4.1: direct install; no data migration needed.
* v2.2.x visual → v2.4.1: superseded visual modules are scheduled for removal;
  legacy overlay prefixes are disabled at boot.
* v2.3.x → v2.4.1: the broken test ids are scheduled for removal.

### Downgrade / rollback

1. Uninstall v2.4.1 in KernelSU (restores backed-up settings).
2. Reboot.
3. Install the previous release ZIP.
4. Reboot.

The v2.2.4 ALL-IN-ONE reference was exercised in the host-side rollback test;
its 18 overlays are re-enabled and v2.4.1 overlays stay disabled.

### Uninstall

* Disables only the overlays owned by the removed module (or the packs without
  a standalone module, for the ALL-IN-ONE).
* Restores `theme_customization_overlay_packages` only if the SystemUI pack
  wrote it.
* Restores gesture settings only if the gestures module is not still installed.
* Keeps wallpapers and tones in shared storage.
* Never removes unrelated modules.

---

## 7. Media compatibility

| Asset | Format | Destination | Requirement |
|---|---|---|---|
| Wallpapers | JPEG 1080×2400, 6 files | `/sdcard/Pictures/SmoothROM/Wallpapers/` | Gallery / wallpaper picker |
| Tones | OGG Vorbis, 5 files | `/sdcard/Ringtones`, `/sdcard/Notifications`, `/sdcard/Alarms` | Android sound picker (MediaStore scan requested) |
| Boot animation | `bootanimation.zip`, 720×1600 JPEG, 12 fps | module `system/media/bootanimation.zip` | KernelSU systemless overlay for `/system` |
| Fonts | user `.ttf` + matching `fonts.xml` | module `system/fonts/` after staging | Matching firmware `fonts.xml` |
| Icon pack | user APK | installed normally | Launcher with icon-pack support |

Android scales the boot animation to the panel; the 720×1600 canvas keeps the
ZIP small.

---

## 8. Fonts and icon packs

Fonts are **not bundled** (no copyrighted redistribution). `install-fonts.sh`
refuses to stage fonts without a user-supplied matching `fonts.xml`, because a
wrong `fonts.xml` can prevent boot. Icon packs are a launcher feature; the
module documents the integration and modifies no system partition.

---

## 9. Gestures

* Opt-in: sample config ships with `ENABLE=0`.
* Only `secure:<key>=<value>` lines are applied.
* Each original value is backed up under `/data/adb/smoothrom/backup/`.
* Uninstall restores the original values and removes the backup.
* A key the ROM rejects is logged, not forced.

---

## 10. Data safety

| Target | Reversal |
|---|---|
| Runtime RRO state | Uninstall disables own overlays and removes only `com.android.shell-<name>-*` cache entries |
| `secure theme_customization_overlay_packages` | Backed up as `srom240_theme`; restored by SystemUI uninstall |
| `secure navigation_mode` and other opt-in keys | Backed up per key; restored on gesture uninstall |
| Shared-storage media | Additive; never deleted |
| `/data/adb/smoothrom/` | Backups removed when restored |
| `/data/local/tmp/srom240_*.pid` | Removed by `trap` on exit |

No user file is deleted. No security feature is disabled.

---

## 11. Known limitations and risks

| Risk | Status / mitigation |
|---|---|
| Resource names differ on this firmware | Runtime lookup gating; absent resources skipped |
| Light-mode appearance | Colour-only overlays; fixed ARGB values may not suit every theme |
| `cmd overlay fabricate` restricted | Service logs and exits without changes |
| Boot animation not applied | Requires KernelSU systemless overlay; ZIP stays inert |
| Android 16 `--user 0` path | Implemented, not device-tested |
| User `fonts.xml` incorrect | Installer refuses without one; bad user file can still affect boot |
| Legacy `smoothrom-lxx521` present | Overlays neutralised; installer warns; tuning scripts keep running |
| Third-party launcher icon packs | Launcher-owned; documented only |
| Boot loop after a bad font/icon experiment | Remove the module in KernelSU / recovery; stock firmware untouched |

---

## 12. Host-side evidence (v2.4.1)

| Stage | Result |
|---|---|
| `make clean && make build` | 9 ZIPs built |
| `make test` | 196 checks passed, 0 failed (static + simulation + lifecycle) |
| `make check` | 116 artifact checks passed, 0 failed |
| `make sums` | `SHA256SUMS.txt` covers 9/9 ZIPs and verifies |
| Overlay uniqueness | 51 names, 51 resources, 0 conflicts |
| Runtime simulation | 51 overlays, 0 duplicates on re-run, legacy cleanup, `disabled.conf`, theme/gesture backup + restore |
| Lifecycle | install → upgrade → partial uninstall → final uninstall → rollback to v2.2.4 |
| v2.4.0 checksums | Preserved in `SHA256SUMS_v2.4.0.txt`, still verify |

These prove script behaviour, not device rendering.

---

## 13. Explicitly not verified

* Physical installation on an LXX521.
* Visual appearance on the actual panel, in light and dark mode.
* ~~Which of the 36 resources exist in the shipping firmware build.~~
  Resolved: 29 of 51 resolve on LXX521 SW_V13 (see validation report).
* SDK 36 `--user 0` overlay operations on a real Android 16 build.
* Boot animation rendering on the device.
* Font and icon-pack behaviour with third-party launchers and user assets.
* Battery/charging animation timing.

Complete `DEVICE_VALIDATION_CHECKLIST_v2.4.1.md` and attach evidence before
describing this build as device-validated.
