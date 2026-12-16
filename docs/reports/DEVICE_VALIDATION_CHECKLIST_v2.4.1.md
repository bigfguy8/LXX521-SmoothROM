# SmoothROM v2.4.1 — Device Validation Checklist

**Device:** Lava Play Ultra 5G (`LXX521`, MediaTek MT6878 / Dimensity 7300)
**Target:** Android 15 / SDK 35 (primary), Android 16 / SDK 36+ (preliminary)
**Root:** KernelSU or KernelSU-Next
**Build under test:** v2.4.1 (branch `v2.4.1-device-validation`)

> **Status of this document.** This is a checklist to be executed on a physical
> LXX521. The build environment used for v2.4.1 had no LXX521 available, so
> every item below is **unverified on hardware**. Do not treat a box as passed
> until you have personally run it and kept the output.

Record for every step:

* date and time
* firmware build id (`getprop ro.build.display.id`)
* Android version and SDK (`getprop ro.build.version.release`, `ro.build.version.sdk`)
* KernelSU / KernelSU-Next version
* which ZIP(s) were installed
* the exact command output

---

## 0. Pre-flight (before installing anything)

- [ ] Bootloader unlock status documented. Unlocking wipes data; do this before
      you have data you care about.
- [ ] Full backup exists (photos, messages, app data).
- [ ] Stock firmware package and `boot`/`init_boot` images archived offline.
- [ ] `sha256sum -c SHA256SUMS.txt` passes for the downloaded ZIPs.
- [ ] `SHA256SUMS.txt` matches the values in `release_notes_v2.4.1.md`.
- [ ] No v2.3.0 / v2.3.1 ZIP is installed (they were empty/broken).
- [ ] KernelSU-Next is working: `su -c id` returns `uid=0`.
- [ ] `su -c 'cmd overlay list'` returns without “unknown command”.
- [ ] Note the current settings so you can compare later:
      ```sh
      su -c 'settings get secure theme_customization_overlay_packages'
      su -c 'settings get secure navigation_mode'
      ```

### Baseline capture

```sh
su -c 'getprop ro.build.display.id'
su -c 'getprop ro.build.version.sdk'
su -c 'cmd overlay list' > /sdcard/srom_before_overlays.txt
su -c 'settings list secure' > /sdcard/srom_before_secure.txt
```

- [ ] Baseline files exist on `/sdcard`.
- [ ] Screenshot of the stock lock screen, notification shade, QS panel, status
      bar and battery/charging screen saved for comparison.

---

## 1. Install (ALL-IN-ONE)

- [ ] Copy `LXX521_SmoothROM_v2.4.1_ALL_IN_ONE_KSU.zip` to the device.
- [ ] KernelSU Manager → Modules → Install from storage → select the ZIP.
- [ ] Installer prints “SmoothROM v2.4.1 ALL-IN-ONE”.
- [ ] Installer does **not** print an SDK rejection.
- [ ] Installer seeds `/data/adb/smoothrom/gestures.conf` with `ENABLE=0`.
- [ ] Reboot completes normally (no boot loop, no recovery boot).
- [ ] `su -c 'ls /data/adb/modules/smoothrom240-allinone'` shows the module.
- [ ] `su -c 'cat /data/adb/modules/smoothrom240-allinone/module.prop'` shows
      `version=v2.4.1` and `versionCode=2410`.

### Overlay inventory

```sh
su -c 'cmd overlay list | grep -c "^\[x\] com.android.shell:srom240_"'
```

- [ ] Count is **51** defined for the ALL-IN-ONE package, of which **29 activate
      on LXX521 SW_V13**; the other 22 are logged as absent and skipped.
- [ ] For an individual module, the count equals that module's pack size
      (SystemUI 14, Lock 13, Status bar 5, Control Center 8, Battery 11).

```sh
su -c 'cmd overlay list | grep "com.android.shell:srom240_"'
```

- [ ] Every line starts with `[x]` (enabled).
- [ ] No duplicate resource is provided by two `srom240_*` overlays.
- [ ] No `ios_glass_*` or `sysui_glass_*` overlay remains enabled.

### Effective values

```sh
su -c 'cmd overlay lookup com.android.systemui color/status_bar_clock_color'
su -c 'cmd overlay lookup android color/system_accent1_500'
su -c 'cmd overlay lookup com.android.systemui color/qs_tile_background'
su -c 'cmd overlay lookup com.android.systemui color/charging_animation_color'
```

- [ ] Clock is `0xfff2f7ff`.
- [ ] Accent is `0xff0a84ff`.
- [ ] QS tile is `0xdca6d5ff`.
- [ ] Charging animation is `0xff0a84ff`.

If a lookup returns an error, that resource is absent on this firmware and the
overlay was skipped by design. Record the resource name; it belongs in the
compatibility report.

### Logs

```sh
su -c 'cat /cache/smoothrom_v241_allinone.log'
```

- [ ] Log contains `service started`.
- [ ] Log contains `ALL-IN-ONE complete`.
- [ ] Any `skip` lines name resources absent from this firmware.
- [ ] No `FAILED` lines other than known-absent resources.
- [ ] No repeated service start within one boot (single-instance lock works).

---

## 2. Visual verification

Compare against the baseline screenshots. Check each independently; a resource
that is absent on this firmware will simply not change.

### 2.1 SystemUI and framework

- [ ] Status-bar clock is readable in dark and light wallpapers.
- [ ] Notification shade scrim matches the frosted panel tone.
- [ ] Notification cards are legible; no black-on-black text.
- [ ] Navigation handle is visible.
- [ ] System accent (switches, sliders, links) is iOS blue.

### 2.2 Lock screen

- [ ] Clock is legible over the wallpaper.
- [ ] PIN dots / pattern trail use the intended blue.
- [ ] Lock icon and shortcut icons are visible.
- [ ] Hint text is readable.
- [ ] No element becomes invisible in light mode.

### 2.3 Quick Settings / Control Center

- [ ] QS tiles are distinguishable on and off.
- [ ] Active tile icons are clearly blue.
- [ ] QS dialog buttons are readable.
- [ ] Header clock is readable.
- [ ] Tile corners are not clipped and spacing looks even.

### 2.4 Battery and charging

- [ ] Battery icon and percentage are readable.
- [ ] Charging bolt / animation uses the charging accent.
- [ ] Charging animation background is not a hard black rectangle.
- [ ] Low-battery and full states remain distinguishable.

### 2.5 Light / dark mode

- [ ] Toggle dark mode off and on.
- [ ] Every surface remains readable in both modes.
- [ ] No overlay causes a white-on-white or black-on-black panel.

> The palette uses fixed ARGB colours. If a firmware derives light-mode colours
> from the same resources, record the result; it is a known limitation of
> colour-only overlays.

---

## 3. Media

- [ ] `ls /sdcard/Pictures/SmoothROM/Wallpapers/` shows 6 JPEGs.
- [ ] Each wallpaper opens in Gallery and can be set as wallpaper.
- [ ] `ls /sdcard/Ringtones /sdcard/Notifications /sdcard/Alarms` shows the
      5 OGG tones.
- [ ] Each tone plays from Settings → Sound.
- [ ] Boot animation plays on reboot (requires KernelSU systemless overlay for
      `/system`).
- [ ] If the stock animation still plays, record it; the rest of the module is
      unaffected.

---

## 4. Gestures (opt-in)

- [ ] Confirm gestures are inactive after a fresh install:
      `su -c 'settings get secure navigation_mode'` is unchanged.
- [ ] Edit `/data/adb/smoothrom/gestures.conf`, set `ENABLE=1`, keep one
      `secure:` line, reboot.
- [ ] The setting changed as requested.
- [ ] The original value is in `/data/adb/smoothrom/backup/`.
- [ ] Disable the module or uninstall it; the original value returns.

> Only `secure:<key>=<value>` lines are applied. Unknown keys are rejected by
> the ROM and logged; they are not forced.

---

## 5. Fonts and icon packs (optional, user-supplied)

- [ ] Read `assets/fonts/README.md` before staging anything.
- [ ] A matching `fonts.xml` is present next to the font files.
- [ ] `install-fonts.sh` refuses to run without it.
- [ ] After a font change, the device still boots. If it does not, remove the
      module in KernelSU recovery and restore the stock fonts.
- [ ] Icon pack is applied by a launcher that supports icon packs; no system
      partition is modified.

---

## 6. Upgrade path (v2.4.0 → v2.4.1)

- [ ] Install v2.4.1 over v2.4.0 without uninstalling first.
- [ ] `module.prop` reports `versionCode=2410`.
- [ ] Overlay count stays 51 defined / 29 active (no duplicates).
- [ ] `/sdcard` media is not duplicated or lost.
- [ ] Gesture and theme backups still restore correctly.

### Legacy upgrade (v2.2.x → v2.4.1)

- [ ] Installer schedules removal of `smoothrom-glass-bundle`,
      `ios-glass-overlay`, `systemui-liquid-glass`.
- [ ] Installer warns about `smoothrom-lxx521` but does not remove it.
- [ ] After reboot, `ios_glass_*` / `sysui_glass_*` overlays are disabled.
- [ ] Unrelated modules are still installed with their `remove` marker absent.

---

## 7. Downgrade / rollback

- [ ] Uninstall v2.4.1 through KernelSU (not by deleting the folder).
- [ ] Reboot.
- [ ] Overlay count for `srom240_*` is 0.
- [ ] Reinstall the previous release ZIP.
- [ ] Reboot.
- [ ] The previous release's overlays are enabled and working.
- [ ] Gesture and theme settings are back to their original values.

Record the v2.2.4 (or chosen) ZIP checksum before reinstalling.

---

## 8. Uninstall

- [ ] Uninstall through KernelSU.
- [ ] Reboot.
- [ ] `cmd overlay list | grep -c srom240_` is 0.
- [ ] `settings get secure theme_customization_overlay_packages` is the
      original value.
- [ ] `settings get secure navigation_mode` is the original value.
- [ ] Wallpapers and tones remain in `/sdcard` (intentional).
- [ ] Unrelated modules remain installed and enabled.
- [ ] Standalone modules installed alongside the ALL-IN-ONE keep their
      overlays when only the ALL-IN-ONE is removed.
- [ ] Stock recovery and firmware are unchanged.

---

## 9. Safety checks

- [ ] `su -c 'mount | grep -E " /(system|vendor|product) "'` shows no new
      read-write mount.
- [ ] `su -c 'getenforce'` still reports `Enforcing`.
- [ ] No `setenforce`, `resetprop`, `magiskpolicy` or `dd` call appears in the
      module scripts.
- [ ] Bootloader remains unlocked as before; recovery is still stock.
- [ ] No partition other than the KernelSU-managed module tree was written.

---

## 10. Evidence to attach to the validation report

- [ ] `srom_before_overlays.txt`, `srom_after_overlays.txt`
- [ ] `srom_before_secure.txt`, `srom_after_secure.txt`
- [ ] `/cache/smoothrom_v241_*.log`
- [ ] Before/after screenshots of: lock screen, shade, QS panel, status bar,
      charging screen, light mode, dark mode
- [ ] `getprop` output (build id, release, SDK)
- [ ] KernelSU / KernelSU-Next version

Only after all items are checked with evidence may a build be described as
**device-validated**.
