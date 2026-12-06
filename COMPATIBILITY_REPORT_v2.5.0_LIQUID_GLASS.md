# Compatibility Report — Android 15 “Liquid Glass” Full System UI

**Report date:** 2026-12-06  
**Repository:** `bigfguy8/LXX521-SmoothROM`  
**Target branch (staged, not applied):** `ios-ultimate-systemui-v250`  
**Requested deliverable:** complete iOS Liquid Glass System UI with seven styles,
MT6878 tuning, full-system coverage, blur/animations, and a safe rollback.

> **Status: COMPATIBILITY CONFIRMED WITH LIMITS — NOTHING NEW WAS INSTALLED.**
> This report is the gate requested before any modification. Read §1, §7 and
> §10 before approving work.

---

## 1. Executive summary

The connected device **is** the intended LAVA LXX521 (MediaTek MT6878,
Android 15 / SDK 35) and it **is** rooted with KernelSU-Next 3.4.2. The root
environment, systemless module path and `cmd overlay` service all work.

However, a **complete** Liquid Glass System UI — real blur, reflections,
animated aurora, dynamic island, spring animations, relaid-out notifications,
recents, launcher, keyboard and screenshot UI — **cannot be delivered by the
mechanism this project uses** (runtime colour RRO via `cmd overlay fabricate`).
That mechanism can only replace **colours and integer/bool values**. It cannot
replace dimensions, drawables, layouts, code or animations.

What is genuinely deliverable, safely and without a reboot:

* Seven **colour themes** built from firmware-verified resources.
* System-wide light/dark Material 3 surface + accent palette (validated on
  this device).
* Status bar, notification shade/cards, Quick Settings / Control Center,
  volume, media, power menu, battery/charging, brightness, nav handle,
  lock-screen accents and system-dialog colours.
* Shared-storage wallpapers/tones and opt-in settings (already in v2.4.x).
* Per-pack opt-out (`disabled.conf`), backups, idempotent apply, rollback.

What requires **a real signed RRO APK + reboot** (medium risk):

* Corner radius, tile shape, notification card shape, spacing/padding,
  panel backgrounds that are drawables rather than colours.

What requires **code injection (LSPosed) or a custom SystemUI** (high risk,
separate project):

* Real-time blur, glass reflections, animated aurora, dynamic island,
  spring/fluid animations, recents/launcher/keyboard/screenshot UI,
  layout and typography changes.

What is **not recommended** on this device:

* Replacing or systemlessly overriding the whole `MtkSystemUI.apk`. The device
  reports a green verified-boot state and a locked bootloader, is A/B, and
  depends on MTK framework overlays. A bad SystemUI replacement can bootloop
  the UI and break OTA/Play Integrity guarantees. The reported boot state is
  probably masked by Tricky Store (see §3), so it cannot be trusted either way.

**Verdict:** **Conditionally compatible.**
Phase 1 (colour themes) is safe and ready. Phase 2 (shape RRO) is possible but
needs a reboot and a rollback test. Phase 3 (blur/animations) is a separate
LSPosed development effort with real bootloop risk. A “complete” one-shot
full-UI replacement is **not** compatible with a safe, systemless workflow on
this firmware.

---

## 2. Device identity (verified over ADB)

| Item | Value |
|---|---|
| Manufacturer | LAVA |
| Model | LAVA LXX521 |
| Device / product | `LXX521` / `LXX521` |
| Board / platform | `k6878v1_64` / `mt6878` |
| SoC | MediaTek Dimensity MT6878 |
| Build fingerprint | `LAVA/LXX521/LXX521:15/AP3A.240905.015.A2/260810:user/release-keys` |
| Display build | `LAVA_LXX521_SW_V13_HW_V1.0_20260811` |
| Android | 15 |
| SDK / first API | 35 / 35 |
| Build type / tags | `user` / `release-keys` |
| Build ID | `AP3A.240905.015.A2` |
| Build date | 2026-08-11 |
| Security patch (system) | **2026-08-05** |
| Security patch (vendor) | 2025-04-05 |
| Kernel | `6.1.115-android14-11-g6b18f0b574ab-ab12901745` (aarch64) |
| CPU | 8 cores, up to 2.00 GHz, `schedutil` |
| ABI | `arm64-v8a` only |
| GPU | ARM Mali-G615 MC2, OpenGL ES 3.2 |
| RAM | 5.57 GB visible (6 GB class) |
| Storage | 107 GB total, 28 GB used, **79 GB free** |
| Battery at scan | 76 %, charging, 37.0 °C, health good |
| Screen | 1080 × 2400, 480 dpi (≈450 ppi), 104 px top cutout |
| Refresh | 120 Hz default, 60 Hz alternative (no 90 Hz mode) |
| HDR | HDR10 / HLG / HDR10+ reported |
| Launcher | `com.android.launcher3` (`SearchLauncher`) |

---

## 3. Root and security posture

| Check | Result |
|---|---|
| Root solution | **KernelSU-Next 3.4.2** (uapi 5), manager `com.rifsxd.ksunext` |
| `su` binary | `/system/bin/su` |
| Root context | `uid=0(root)`, `u:r:ksu:s0` |
| SELinux | **Enforcing** |
| `ksud` | `/data/adb/ksud` present, module install supported |
| A/B partitions | **Yes** (`ro.build.ab_update=true`, slot `_a`) |
| Encryption | `ro.crypto.state=encrypted` |
| Reported verified boot | `ro.boot.verifiedbootstate=green` |
| Reported bootloader lock | `ro.boot.flash.locked=1` |
| **Caveat** | **Tricky Store v1.0.6.1 is installed and actively rewriting Play Integrity props** (`custom.pif.prop` touched during this scan). The green/locked values are therefore **not trustworthy**. Treat the real boot state as unknown and assume unlocked/verity-disabled until proven in fastboot. |

**Consequences**

* Systemless KernelSU work is safe and does not touch partitions.
* Flashing, `fastboot`, recovery changes, `init_boot` patching, or replacing
  `MtkSystemUI.apk` are **out of scope** and must not be attempted.
* Never auto-unlock the bootloader, never flash `preloader`, `nvram`,
  `nvdata`, `modem` or `persist`.

---

## 4. SystemUI and framework compatibility

| Component | Detail |
|---|---|
| SystemUI package | `com.android.systemui` |
| APK | `/system_ext/priv-app/MtkSystemUI/MtkSystemUI.apk` (65.8 MB) |
| versionName / code / target | `15` / `35` / `35` |
| framework-res | `/system/framework/framework-res.apk` (29.9 MB) |
| UI toolkit | MTK SystemUI on Material 3 dynamic colours |
| Existing dynamic overlays | `com.android.systemui:neutral`, `:accent`, `:dynamic` are **enabled** |
| Existing MTK framework overlays | `com.mediatek.frameworkresoverlay`, `com.mediatek.FrameworkResOverlayExt` (enabled) |
| Hardware acceleration | GPU-backed: Mali-G615 MC2, GLES 3.2; Vulkan hardware `mali` |
| SystemUI plugins | Plugin API exists (`com.android.systemui.permission.PLUGIN`, signature); no third-party plugin packages installed |

**Resource table (from the actual APK, `aapt2`):**

| Type | Count |
|---|---|
| colour | 444 |
| dimension | 1,510 |
| drawable | 2,643 |
| integer | 106 |
| bool | 107 |
| layout | 474 |
| style | 690 |

**Mechanism limits (measured, not assumed)**

* `cmd overlay fabricate` accepts only encoded value types **16–31**
  (`int`, `bool`, ARGB/RGB colours). Passing a dimension type is rejected with
  `dataType is out of range of [16, 31]`.
* Therefore **dimensions, drawables, layouts, fonts, styles and code cannot be
  overridden** by the current runtime mechanism.
* Fully-qualified lookups are mandatory on this build:
  `cmd overlay lookup <pkg> <pkg>:type/name`.
* Fabricated overlays target `android` (framework) or `com.android.systemui`.
  Framework `system_*_light` / `system_*_dark` surface colours **do** propagate
  to SystemUI and Settings after a real SystemUI restart (validated).
* `am force-stop com.android.systemui` is a **no-op** on this firmware.
  `kill -9 $(pidof com.android.systemui)` is required to reload idmaps.
* The status bar clock **already adapts** to light/dark backgrounds via the
  system light-bar controller. v2.4.1’s forced `#f2f7ff` was unnecessary and
  is being removed. (Verified: on a light Settings surface the clock renders
  dark even with the overlay enabled.)

**Blur**

* No `ro.surface_flinger.*blur*` property is present.
* `disable_window_blurs` is unset (`null`).
* SurfaceFlinger reports only generic `no blur` layer reasons.
* **Real-time background blur is not verified and must not be claimed.**

---

## 5. Existing modifications and conflicts

| Module | Version | State |
|---|---|---|
| `smoothrom240-allinone` | v2.4.1 | Installed **with `update` marker** (`/data/adb/modules_update/...` staged); a reboot will commit it |
| `smoothrom-lxx521` | v2.2.2 | Still active (legacy tuning scripts) |
| `rezygisk` | v1.0.0 | Active |
| `tricky_store` | v1.0.6.1 | Active; rewrites integrity props |
| `zygisk_lsposed` | v2.0.1 | Active (option for hooks, not used yet) |
| `ios-glass-overlay` | v1.0 | `disable` + `remove` → removed on reboot |
| `systemui-liquid-glass` | v1.0 | `disable` + `remove` → removed on reboot |

| Overlay state | Count / note |
|---|---|
| Enabled overlays | 56 |
| Disabled overlays | 20 |
| Active `srom240_*` | 29 (v2.4.1 palette) |
| Dynamic palette | `neutral`, `accent`, `dynamic` **enabled** — must be disabled for a deterministic static palette |
| Legacy `ios_glass_*` / `sysui_glass_*` | staged/disabled but still listed |
| Test overlays from this probe | 12 × `zztest_*`, **disabled**, cache removed, inert; can be cleared at the next reboot |

**Conflicts to resolve before Phase 1**

1. Disable `com.android.systemui:neutral`, `:accent`, `:dynamic` (they override
   the same framework colours and make results order-dependent).
2. Decide what to do with `smoothrom-lxx521` v2.2.2 (its tuning scripts still
   run; not a colour conflict, but it is unmanaged).
3. The pending `smoothrom240-allinone` **update** will commit on reboot. Phase 1
   should install as the replacement, or the user should reboot once first.
4. `ios-glass-overlay` and `systemui-liquid-glass` will be removed on reboot.

---

## 6. What “root unavailable” would have meant

Root **is** available, so this is informational only. Without root, the honest
options would be: launcher icon packs/wallpapers, a user-installed launcher,
accessibility-based tweaks, and per-app themes. No SystemUI colours, no overlays,
no system-level glass. Nothing in this report depends on that fallback.

---

## 7. Capability matrix (per requested area)

Legend: **✅** safe with colour RRO · **⚠️** needs a real RRO APK + reboot ·
**❌** needs code hooks / custom SystemUI (not achievable with colours) ·
**—** not applicable / not present on this firmware.

| Requested area | Verdict | How / why |
|---|---|---|
| Status bar colours, clock, icons | ✅ | Framework/SystemUI colours; clock already adaptive |
| Notification shade background | ✅ | `system_surface_dim_light/_dark` |
| Notification cards | ✅ | `system_surface_container_high_light/_dark` + text pairs |
| Notification grouping / timestamps / actions | — | Stock Android features; preserved, not modified |
| Quick Settings tiles (on/off) | ✅ | `neutral1_800` + `accent1_100` / container pairs |
| Wi-Fi / Bluetooth / data / airplane / torch tiles | ✅ (colour only) | Tile icons/colours; behaviour is stock |
| Brightness slider | ✅ (colour only) | `brightness_slider_*` selectors |
| Volume panel | ✅ | `volume_dialog_*` (dark glass in both modes) |
| Media player controls | ✅ (colour only) | Media button/seek colours; layout is stock |
| Power menu | ✅ | `global_actions_*` (dark glass) |
| Lock-screen accents / shadow / avatar | ✅ (partial) | MTK resources present |
| Lock-screen clock typography/layout | ❌ | Required resources absent; layout/code change |
| Always-On Display | ❌ | Not exposed / needs code |
| Notification card **shape**, corner radius, padding | ⚠️ | Dimensions/drawables; needs real RRO APK + reboot |
| QS tile shape / radius | ⚠️ | `qs_corner_radius` is a dimension |
| System-wide corner radius | ⚠️ | Dimension resources |
| Settings app surfaces/accents | ✅ | Framework `system_*` palette |
| Permission dialogs / system popups | ✅ (colour) | `sud_glif_*`, Material surfaces |
| Screenshot / screen-recording UI | ❌ | SystemUI code/layout |
| Keyboard / input UI | ❌ | Separate IME app; not SystemUI |
| Recents / multitasking | ❌ | Launcher/SystemUI code |
| Home screen / app drawer | ❌ | Launcher app |
| Floating windows / split screen | ❌ | Window manager / SystemUI code |
| Navigation gesture animations | ❌ | Code |
| System transitions / touch feedback | ❌ | Code |
| Real-time blur | ❌ | No blur property/support evidence |
| Glass reflections / highlights | ❌ | Rendering/code, not a colour |
| Animated aurora gradients | ❌ | Animation/code; only static colours possible |
| Dynamic island-style notification UI | ❌ | Custom view/code |
| Spring / fluid animations | ❌ | Code |
| Adaptive dark/light | ✅ | Separate `_light` / `_dark` resources |
| Battery / charging colours | ✅ | `bv_battery_*`, `batterymeter_*` |
| Charging animation itself | ❌ | Animation; resource absent |
| MT6878 CPU/GPU/RAM tuning | ⚠️ | Scripts only; must be opt-in and measured; not UI |
| 60/90/120 Hz optimisation | ⚠️ | 60/120 supported; 90 not present. Scripts can pin modes, not add 90 |

---

## 8. The seven styles: what can actually be delivered

All seven can be delivered as **distinct colour palettes** (light + dark).
Only the iOS-style palette is close to “native”, because the rest of the
“glass” effect depends on blur/reflection/animation, which this firmware and
mechanism do not provide.

| Style | Colour theme | Real blur / reflection / animation |
|---|---|---|
| Crystal Liquid Glass | ✅ crystal-white/ice-blue surfaces | ❌ reflections and transparency depth are colour-only |
| iOS Liquid Glass | ✅ full iOS blue/navy/light-blue palette | ❌ no real-time blur; translucency is simulated with alpha colours |
| Frosted Glass Pro | ✅ layered grey/blue surfaces | ❌ no frosted blur; soft-shadow depth only via colours |
| Neon Liquid Glass | ✅ dark glass + cyan/purple accents | ❌ no glow animation; static accent colours only |
| Aqua Glass UI | ✅ blue/aqua surfaces | ❌ no watery reflections or fluid transitions |
| Minimal Luxury Glass | ✅ black/white/graphite palette | ❌ no typography/layout changes |
| Dynamic Aurora Glass | ✅ static aurora-inspired gradient colours | ❌ no animated gradients or adaptive lighting |

**Honest naming:** these are **seven Liquid-Glass colour themes**, not seven
runtime visual engines. Marketing them as full animated themes would be false.

---

## 9. Safety, backup and rollback

Existing safety net (already on device):

* `/sdcard/SmoothROM_backup/2026-12-06_v241_pre/` — overlay list, settings,
  modules, device info.
* KernelSU systemless install; no `/system`, `/vendor` or `/product` writes.
* `disabled.conf` per-pack opt-out; idempotent service; no auto-reboot.
* Uninstall hook disables only this module’s overlay prefixes and restores the
  theme setting; copied wallpapers/tones are intentionally kept.

Required additions before Phase 1 install:

1. Fresh pre-install snapshot of overlays, modules, theme/night settings.
2. A **one-command rollback** that disables all `srom250_*` prefixes and
   restarts SystemUI via `kill -9` (not `am force-stop`).
3. A check that no OTA/firmware update is pending (A/B slot `_a`).
4. No reboot without explicit approval; no flashing of any partition.
5. Bootloop guard: if SystemUI fails twice, disable the module’s overlays;
   document KernelSU safe-mode entry.

---

## 10. Recommended phased plan (approval required)

### Phase 0 — pre-flight (no UI change)

* Freeze/confirm: disable `com.android.systemui:neutral/accent/dynamic`.
* Decide the fate of `smoothrom-lxx521` v2.2.2 and the pending v2.4.1 update.
* Take a fresh backup.
* Choose one or more of the seven colour styles.

### Phase 1 — colour themes, safe, no reboot (recommended first)

* Apply the chosen palette via `cmd overlay fabricate` only.
* Framework light/dark surfaces + accents, SystemUI surfaces, notifications,
  QS/CC, volume, media, power, battery/charging, brightness, nav handle,
  lock-screen accents, dialogs.
* Real SystemUI restart with `kill -9` only when something changed.
* Capture genuine screenshots in light and dark; verify contrast and stability.
* Deliver: ALL-IN-ONE ZIP + individual packs + SHA256SUMS + report.

### Phase 2 — shape/drawable RRO APK, requires reboot (optional, medium risk)

* Build a signed RRO APK that overrides **dimensions/drawables** (corner
  radius, tile/notification shapes, panel backgrounds).
* Mount systemlessly through KernelSU, reboot, verify, keep a rollback ZIP.
* This is the only way to get real shape changes without code.

### Phase 3 — LSPosed hooks for blur/animations, high risk (optional, separate)

* LSPosed v2.0.1 is available, but hooks are version-specific, can bootloop
  SystemUI, and must be validated per firmware update.
* Only if explicitly requested; not part of a “safe theme”.

### Not offered

* Full `MtkSystemUI.apk` replacement, recovery/partition edits, bootloader
  unlock, or any flashing. These conflict with the safety constraints and the
  reported verified-boot/A-B state.

---

## 11. Evidence (read-only commands)

```sh
adb shell getprop ro.product.model                 # LAVA LXX521
adb shell getprop ro.board.platform                # mt6878
adb shell getprop ro.build.version.sdk             # 35
adb shell getprop ro.build.version.security_patch  # 2026-08-05
adb shell getprop ro.boot.verifiedbootstate        # green (likely spoofed)
adb shell getprop ro.boot.flash.locked             # 1 (likely spoofed)
adb shell getprop ro.boot.slot_suffix              # _a
adb shell su -c id                                 # uid=0, u:r:ksu:s0
adb shell getenforce                               # Enforcing
adb shell /data/adb/ksud -V                        # 3.4.2 (uapi: 5)
adb shell pm path com.android.systemui             # /system_ext/priv-app/MtkSystemUI/MtkSystemUI.apk
adb shell cmd overlay help                         # fabricate accepts 16..31 only
adb shell cmd overlay lookup android android:color/system_surface_container_high_light
adb shell dumpsys display | grep -E 'supportedModes|renderFrameRate'
adb shell dumpsys SurfaceFlinger | grep -i GLES    # Mali-G615 MC2
adb shell getprop | grep -i blur                   # no blur props
```

Full raw captures are kept in the local (git-ignored) work area; the device
serial was never collected.

---

## 12. Privacy

* No serial number, IMEI, phone number, MAC address or account identifier is
  included in this report.
* Screenshots from earlier validation contain personal notifications and are
  kept local, git-ignored, and not published.

---

## 13. Decision requested

Please confirm:

1. **Device/root verification** — accept the findings in §2–§4?
2. **Scope** — proceed with **Phase 1 colour themes** only, or also authorise
   Phase 2 (reboot + RRO APK) and/or Phase 3 (LSPosed hooks)?
3. **Style** — which of the seven palettes should be the default (or deliver
   all seven as selectable presets)?
4. **Conflicts** — may I disable the three dynamic palette overlays and remove
   the inert `zztest_*` entries at the next reboot?
5. **Reboot** — Phase 1 needs no reboot; Phase 2 does. Confirm whether a manual
   reboot is permitted when a build is ready.

No new module will be installed, no overlay will be applied and no reboot will
occur until you confirm.
