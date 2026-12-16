# SmoothROM v2.4.0 — Device Compatibility Report

**Device:** Lava Play Ultra 5G
**Model / codename:** LXX521
**SoC:** MediaTek MT6878 (Dimensity 7300)
**Primary target:** Android 15 (SDK 35)
**Preliminary target:** Android 16 (SDK 36+)

> This report states what the code supports and what was actually exercised.
> No physical LXX521 was available in the build environment, so on-device
> visual verification is **not** claimed. The checklist in §7 is provided for
> the first device run.

---

## 1. Support matrix

| Platform | Status | Notes |
|---|---|---|
| Android 15 / SDK 35 | **Primary** | Default fabricate/enable path |
| Android 16 / SDK 36+ | **Preliminary** | Uses `--user 0` for fabricate/enable; code path present, not device-tested |
| Android 14 / SDK 34 | Accepted, untested | Installer minimum is SDK 34 |
| Android 13 / SDK 33 or lower | Refused | Installer exits with a message |
| SDK 37+ | Accepted with warning | Treated as untested |

Required: KernelSU or KernelSU-Next with a working `cmd overlay` service.
Root alone (e.g. plain `su` without KernelSU module mounting) is not enough for
the ZIP installation flow.

---

## 2. What is systemless

* All colours are runtime Resource Overlays (`cmd overlay fabricate`).
* No `/system`, `/vendor` or `/product` file is written or remounted.
* EROFS firmware is therefore not modified.
* Wallpapers and tones are copied to shared storage as **new** files.
* The boot animation is the only `/system` payload; it is applied by KernelSU’s
  systemless overlay if that feature is active, otherwise it is inert.

---

## 3. Firmware resource gating

Before every overlay, the library runs:

```sh
cmd overlay lookup <package> <resource>
```

* **Resource present** → fabricate with `0x1c` (ARGB8) and enable.
* **Resource absent** → log `skip <name> (... absent on this firmware)` and
  continue. No error, no partial state.
* **`cmd overlay lookup` unsupported** → optimistically attempt fabricate; a
  failure is logged and is a safe no-op.

This means a firmware that lacks a given colour resource simply gets fewer
overlays; it cannot be broken by a missing resource.

Expected log lines (per module under `/cache/smoothrom_v240_<key>.log`):

```
... skip srom240_bat_anim (com.android.systemui:color/charging_animation_color absent on this firmware)
... enabled srom240_sysui_clock (com.android.systemui:color/status_bar_clock_color=0xFFE8F4FF)
... no changes - SystemUI left running
```

---

## 4. Overlay inventory (36)

### SystemUI Ultimate (11)

| Overlay | Target resource | Value |
|---|---|---|
| `srom240_sysui_clock` | `com.android.systemui:color/status_bar_clock_color` | `0xFFE8F4FF` |
| `srom240_sysui_shade` | `com.android.systemui:color/shade_scrim_background_dark` | `0xEB1A2433` |
| `srom240_sysui_surface` | `com.android.systemui:color/settingslib_materialColorSurfaceContainerHighest` | `0xF52A3B52` |
| `srom240_sysui_navbar` | `com.android.systemui:color/navigation_bar_home_handle_dark_color` | `0xFFEAF6FF` |
| `srom240_sysui_notif` | `com.android.systemui:color/notification_legacy_background_color` | `0xF51A2433` |
| `srom240_fw_neutral900` | `android:color/system_neutral1_900` | `0xFF1A2433` |
| `srom240_fw_accent100` | `android:color/system_accent1_100` | `0xFFA6D5FF` |
| `srom240_fw_accent200` | `android:color/system_accent1_200` | `0xFF6DB3F2` |
| `srom240_fw_accent300` | `android:color/system_accent1_300` | `0xFF4AA3FF` |
| `srom240_fw_accent500` | `android:color/system_accent1_500` | `0xFF0A84FF` |
| `srom240_fw_bgdark` | `android:color/system_background_dark` | `0xFF0E1520` |

### iOS Lock Screen (9)

| Overlay | Target resource | Value |
|---|---|---|
| `srom240_lock_clock` | `com.android.systemui:color/keyguard_clock_color` | `0xFFF2F7FF` |
| `srom240_lock_digital` | `com.android.systemui:color/keyguard_clock_digital_color` | `0xFFF2F7FF` |
| `srom240_lock_analog` | `com.android.systemui:color/keyguard_clock_analog_color` | `0xFFE8F4FF` |
| `srom240_lock_pin` | `com.android.systemui:color/keyguard_pin_color` | `0xFF0A84FF` |
| `srom240_lock_pattern` | `com.android.systemui:color/keyguard_pattern_color` | `0xFF4AA3FF` |
| `srom240_lock_lockicon` | `com.android.systemui:color/keyguard_lock_icon_color` | `0xFFEAF6FF` |
| `srom240_lock_afford` | `com.android.systemui:color/keyguard_affordance_icon_color` | `0xFFA6D5FF` |
| `srom240_lock_shortcut` | `com.android.systemui:color/lockscreen_shortcut_icon_color` | `0xFFE8F4FF` |
| `srom240_lock_hint` | `com.android.systemui:color/wallpaper_lock_hint_text_color` | `0xFFA6D5FF` |

### iOS Status Bar (4)

| Overlay | Target resource | Value |
|---|---|---|
| `srom240_sb_icon` | `com.android.systemui:color/status_bar_icon_color` | `0xFFF2F7FF` |
| `srom240_sb_notif` | `com.android.systemui:color/status_bar_notification_icon_color` | `0xFFF2F7FF` |
| `srom240_sb_net` | `com.android.systemui:color/connected_network_primary_color` | `0xFF0A84FF` |
| `srom240_sb_bg` | `com.android.systemui:color/status_bar_background` | `0xE61A2433` |

### iOS Control Center (6)

| Overlay | Target resource | Value |
|---|---|---|
| `srom240_cc_tile` | `com.android.systemui:color/qs_tile_background` | `0xE0A6D5FF` |
| `srom240_cc_tileon` | `com.android.systemui:color/qs_tile_active_icon` | `0xE60A84FF` |
| `srom240_cc_qsbtn` | `com.android.systemui:color/qs_dialog_btn_filled_background` | `0xE60A84FF` |
| `srom240_cc_shade` | `com.android.systemui:color/shade_background` | `0xEB1A2433` |
| `srom240_cc_text` | `com.android.systemui:color/notification_primary_text_color` | `0xFFF6FAFF` |
| `srom240_cc_header` | `com.android.systemui:color/qs_header_clock_color` | `0xFFE8F4FF` |

### iOS Battery (6)

| Overlay | Target resource | Value |
|---|---|---|
| `srom240_bat_icon` | `com.android.systemui:color/battery_icon_color` | `0xFFF2F7FF` |
| `srom240_bat_text` | `com.android.systemui:color/battery_text_color` | `0xFFF2F7FF` |
| `srom240_bat_charge` | `com.android.systemui:color/battery_charging_color` | `0xFF34C759` |
| `srom240_bat_anim` | `com.android.systemui:color/charging_animation_color` | `0xFF0A84FF` |
| `srom240_bat_animbg` | `com.android.systemui:color/charging_animation_background_color` | `0xFF0E1520` |
| `srom240_bat_level` | `com.android.systemui:color/battery_level_text_color` | `0xFFF2F7FF` |

Any row missing from the device firmware is skipped automatically.

---

## 5. Media compatibility

| Asset | Format | Where it goes | Requirement |
|---|---|---|---|
| Wallpapers | JPEG 1080×2400, 6 files | `/sdcard/Pictures/SmoothROM/Wallpapers/` and module `system/media/wallpapers/` | Gallery / wallpaper picker |
| Tones | OGG Vorbis, 5 files | `/sdcard/Ringtones`, `/sdcard/Notifications`, `/sdcard/Alarms` | Android sound picker (MediaStore scan requested) |
| Boot animation | `bootanimation.zip`, 720×1600 JPEG frames, 12 fps | module `system/media/bootanimation.zip` | KernelSU systemless overlay for `/system` |
| Fonts | user-supplied `.ttf` + `fonts.xml` | module `system/fonts/` after manual staging | Matching firmware `fonts.xml` |
| Icon pack | user-supplied APK | installed normally | Launcher with icon-pack support |

Android scales the boot animation to the panel; the 720×1600 canvas is used to
keep the module small.

---

## 6. Installation compatibility

1. KernelSU / KernelSU-Next, Android 14+ (Android 15 primary).
2. Verify the ZIP with `sha256sum -c SHA256SUMS.txt`.
3. Install the ALL-IN-ONE ZIP **or** the individual modules in the manager.
4. Reboot once.

The installer:

* refuses SDK < 34;
* warns on SDK 37+;
* schedules removal of the broken v2.3.x test ids and the superseded pure-visual
  v2.2.x modules;
* warns (does not remove) if the mixed `smoothrom-lxx521` module is present;
* seeds `/data/adb/smoothrom/gestures.conf` with `ENABLE=0`.

### Coexistence

* v2.4.0 individual modules + ALL-IN-ONE: safe, shared overlay names are
  idempotent (verified).
* v2.2.x visual overlays: disabled at boot by `srom_cleanup_legacy`; preferred
  action is to uninstall the old visual module.
* v2.2.4 `smoothrom-lxx521` tuning module: overlays neutralised, tuning scripts
  continue. Uninstall it if you want a clean v2.4.0-only setup.

---

## 7. On-device verification checklist

Run after the first reboot. `su -c` assumes a root shell.

### 7.1 Overlay count

```sh
su -c 'cmd overlay list | grep -c "^\[x\] com.android.shell:srom240_"'
# ALL-IN-ONE expected: 36
# individual modules: sum of their pack counts
```

### 7.2 Effective colour values

```sh
su -c 'cmd overlay lookup com.android.systemui color/status_bar_clock_color'
# expected: 0xffe8f4ff

su -c 'cmd overlay lookup android color/system_accent1_500'
# expected: 0xff0a84ff

su -c 'cmd overlay lookup com.android.systemui color/qs_tile_background'
# expected: 0xe0a6d5ff
```

If a command returns an error, that resource is not on this firmware and the
corresponding overlay was skipped by design.

### 7.3 Logs

```sh
su -c 'cat /cache/smoothrom_v240_allinone.log'
# individual: /cache/smoothrom_v240_systemui.log, _lockscreen.log,
#             _statusbar.log, _controlcenter.log, _battery.log
```

Look for `skip ... absent on this firmware`, `FAILED ...`, and
`changes applied - restarting com.android.systemui`.

### 7.4 Theme-source backup

```sh
su -c 'settings get secure theme_customization_overlay_packages'
su -c 'ls /data/adb/smoothrom/backup/'
su -c 'cat /data/adb/smoothrom/backup/srom240_theme.theme_customization_overlay_packages'
```

The setting should be `{}` if it previously contained `home_wallpaper`; the
backup holds the original value and is restored on uninstall.

### 7.5 Media

```sh
ls /sdcard/Pictures/SmoothROM/Wallpapers/       # 6 JPEGs
ls /sdcard/Ringtones /sdcard/Notifications /sdcard/Alarms   # 5 OGGs total
```

### 7.6 Gestures (opt-in)

```sh
su -c 'sed -i "s/^ENABLE=0/ENABLE=1/" /data/adb/smoothrom/gestures.conf'
# reboot
su -c 'settings get secure navigation_mode'      # expected: 2
```

Uninstall the gesture module to restore the previous value captured in
`/data/adb/smoothrom/backup/`.

### 7.7 Boot animation

```sh
unzip -l /data/adb/modules/smoothrom240-soundanim/system/media/bootanimation.zip | head
```

Reboot and observe. If the stock animation still plays, KernelSU’s systemless
overlay for `/system` is not active on that setup; the rest of the module is
unaffected.

### 7.8 Uninstall

Uninstall via KernelSU, reboot, then:

```sh
su -c 'cmd overlay list | grep -c "^\[x\] com.android.shell:srom240_"'
# expected: 0
su -c 'settings get secure theme_customization_overlay_packages'
# expected: original value restored
ls /sdcard/Pictures/SmoothROM/Wallpapers/    # still present (intentional)
```

---

## 8. Troubleshooting

| Symptom | Likely cause | Action |
|---|---|---|
| No colour change | Resource absent on firmware | Check log for `skip`; nothing to fix |
| Some panels changed, others not | Partial resource availability | Expected; log lists each skip |
| No change at all | `cmd overlay` unavailable or another overlay wins | Check log; remove conflicting legacy module |
| Colours revert after reboot | Legacy module re-enables its overlays | Uninstall superseded v2.2.x visual module |
| Boot animation unchanged | KernelSU overlay for `/system` inactive | Expected on such setups |
| Fonts not applied | No `.ttf`/`fonts.xml` staged | Follow `assets/fonts/README.md` |
| Gesture change not applied | `ENABLE` still `0`, or key rejected by ROM | Check log; only listed keys are written |
| Installer rejects the ZIP | SDK < 34 | Unsupported platform |

---

## 9. Explicitly not verified

* Physical installation on an LXX521.
* Visual appearance of any overlay on the actual panel.
* Whether every listed resource exists in the SW_V13 firmware.
* SDK 36 `--user 0` overlay operations on a real Android 16 build.
* Boot animation rendering on the device.
* Font/icon-pack behaviour with third-party launchers and user assets.

These remain user-verifiable with §7; no positive claim is made for them.
