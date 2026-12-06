# SmoothROM v2.4.1 — Device Validation & Refinement

**Release date:** 2026-12-06
**Branch:** `v2.4.1-device-validation`
**Base commit (preserved):** `c0e21d6` on `ios-experience-edition`
**Device target:** Lava Play Ultra 5G — `LXX521` / MediaTek MT6878
**Android target:** Android 15 (SDK 35) primary; Android 16 (SDK 36+) preliminary

v2.4.1 is a validation and refinement release on top of v2.4.0. It preserves
commit `c0e21d6`, every earlier branch and every release tag. It does not
force-push and does not modify existing release tags.

---

## 1. What changed

### 1.1 Device-safety fixes (behavioural)

| Fix | Before (v2.4.0) | v2.4.1 |
|---|---|---|
| Uninstalling an individual module restored the theme setting | Every pack's uninstall called `srom_setting_restore_all srom240_theme` | Only the SystemUI module, which is the only writer of that setting, restores it |
| Uninstalling SystemUI left framework overlays enabled | Disabled `srom240_sysui` only | Also disables `srom240_fw` |
| Removing ALL-IN-ONE disabled standalone modules' overlays | Disabled every `srom240_*` overlay | Checks which standalone modules are installed and keeps their packs |
| Pack opt-out required uninstalling a module | Not available | `/data/adb/smoothrom/disabled.conf` skips a pack and disables its overlays |
| Unrelated modules during upgrade | Not explicitly asserted | Lifecycle test creates an unrelated module and asserts it is untouched |

### 1.2 Visual refinement

The 36 resource names are unchanged. Values were adjusted for a more consistent
iOS-blue hierarchy and clearer glass layering:

| Element | v2.4.0 | v2.4.1 | Reason |
|---|---|---|---|
| Status-bar clock | `0xFFE8F4FF` | `0xFFF2F7FF` | Match lock-screen foreground |
| Shade scrim | `0xEB1A2433` | `0xE61A2433` | Slightly clearer wallpaper through glass |
| Surface container | `0xF52A3B52` | `0xF02A3B52` | Consistent glass alpha |
| Nav handle | `0xFFEAF6FF` | `0xFFF2F7FF` | Single foreground white |
| Notification background | `0xF51A2433` | `0xF01A2433` | Consistent glass alpha |
| Status-bar background | `0xE61A2433` | `0xE01A2433` | Subtle depth separation |
| QS tile (off) | `0xE0A6D5FF` | `0xDCA6D5FF` | Lighter iOS glass tile |
| QS tile (on) icon | `0xE60A84FF` | `0xFF0A84FF` | Opaque, unambiguous active state |
| QS dialog button | `0xE60A84FF` | `0xFF0A84FF` | Matches active tile |
| QS shade | `0xEB1A2433` | `0xE61A2433` | Align with notification shade |
| QS header clock | `0xFFE8F4FF` | `0xFFF2F7FF` | Single foreground white |
| Charging accent | `0xFF34C759` | `0xFF30D158` | iOS system green |

Lock-screen analog clock, lock icon and shortcut icon also move to
`0xFFF2F7FF` so all primary foreground elements share one value. Pattern stays
`0xFF4AA3FF` and accent stays `0xFF0A84FF`.

Preview images (generated from the overlay definitions, **not** device
screenshots) are in `docs/v2.4.1/`:

* `palette_before_after.png`
* `simulated_ui_before.png` / `simulated_ui_after.png`
* `simulated_ui_side_by_side.png`

### 1.3 Unchanged design

* 36 overlays, `srom240_*` namespace, runtime lookup gating.
* Shared overlay names between individual modules and ALL-IN-ONE.
* Systemless operation; no firmware remount.
* Opt-in gestures with backup/restore.
* Bundled assets: 6 wallpapers, 5 tones, original boot animation.

---

## 2. Artifacts

All ZIPs are built from source in this branch. `SHA256SUMS.txt` covers all nine.

| ZIP | Size | SHA-256 |
|---|---|---|
| `LXX521_SmoothROM_v2.4.1_ALL_IN_ONE_KSU.zip` | 1.8 MB | `2b28ed9f225e0cdf13931ad9ccb1f3e9ef40a1fbd48b974f9019429685d32301` |
| `LXX521_SmoothROM_v2.4.1_SystemUI_Ultimate_KSU.zip` | 9 KB | `c3ce0b869e4b6ad920ee63bb513849d73e7cc286224f0ba4d4ee99890f6c9d2e` |
| `LXX521_SmoothROM_v2.4.1_iOS_LockScreen_KSU.zip` | 9 KB | `bec2406712b1c1693ebf5e000610ce369d90bc9a7b96b97eb302a88afafc8008` |
| `LXX521_SmoothROM_v2.4.1_iOS_StatusBar_KSU.zip` | 9 KB | `6980c5bcf2b2cd57827a9d545b2c03cd905bccda60aa7db4d111dddc4e351739` |
| `LXX521_SmoothROM_v2.4.1_iOS_ControlCenter_KSU.zip` | 9 KB | `8cc72734ef9b6751cd757ef729a9bb9e39862439335c54a8f7f0d913b689b0fe` |
| `LXX521_SmoothROM_v2.4.1_iOS_Battery_KSU.zip` | 9 KB | `2e8f6ba2de6c1f18c82b0ceb9a084f70a0c83053afb55618e34f150367d6510a` |
| `LXX521_SmoothROM_v2.4.1_iOS_Visual_Assets_KSU.zip` | 375 KB | `a6d7afed52e465e453727d8b27696e785daa52dc827370e0c8bdff23f549f6fb` |
| `LXX521_SmoothROM_v2.4.1_iOS_Sounds_BootAnimation_KSU.zip` | 1.4 MB | `4ff9c909cd00190f2f9f09ef566cb998c4237bec71cd746bbecab3b110ae66e5` |
| `LXX521_SmoothROM_v2.4.1_iOS_Gestures_KSU.zip` | 9 KB | `dd778a1a24c81ea6aa028f6efdde0a84761bf610324cacfb4451661166b85c05` |

v2.4.0 checksums are archived unchanged in `SHA256SUMS_v2.4.0.txt` and still
verify. The v2.4.0 ZIPs are left in place.

---

## 3. Verification

Executed in this branch:

```sh
make clean
make build
make test
make check
make sums
```

| Stage | Result |
|---|---|
| `make build` | 9 ZIPs + 9 sidecar checksums |
| `make test` | **196 checks passed, 0 failed** |
| `make check` | **116 artifact checks passed, 0 failed** |
| `make sums` | 9/9 ZIPs covered and verified |

What the tests cover:

* shell syntax, `module.prop` metadata, version `v2.4.1` / versionCode `2410`;
* 36 unique overlay names and resources, valid ARGB literals;
* shared-library contract for every module call;
* safety guardrails (no remount/SELinux/`/system` writes);
* runtime simulation: 36 overlays, idempotent re-run, legacy cleanup,
  `disabled.conf`, theme and gesture backup/restore;
* lifecycle: install → upgrade → uninstall → rollback, unrelated-module safety,
  standalone-module preservation.

### Not performed

* **No physical LXX521 installation.**
* **No visual test on the device** (see the generated previews and their
  disclaimer).
* **No performance measurement.**
* **No SDK 36 device test.**

No claim of measured visual or performance improvement is made. No claim of
device validation is made.

---

## 4. Install

1. Verify:
   ```sh
   sha256sum -c SHA256SUMS.txt
   ```
2. Copy the ALL-IN-ONE ZIP or the individual modules to the phone.
3. KernelSU / KernelSU-Next Manager → Modules → Install from storage → reboot.

Individual modules can be installed on top of the ALL-IN-ONE build: they share
overlay names and skip values that are already correct.

### Optional pack opt-out

Edit `/data/adb/smoothrom/disabled.conf` (create it if absent) and list one pack
per line: `systemui`, `lockscreen`, `statusbar`, `controlcenter`, `battery`.
Reboot. Remove the line and reboot to re-enable.

---

## 5. Upgrade, downgrade, uninstall

* **From v2.4.0:** install normally. Same 36 resource names; no duplicate
  overlays.
* **From v2.2.x:** installer schedules removal of superseded pure-visual
  modules; legacy `ios_glass_*` / `sysui_glass_*` overlays are disabled at boot.
  The mixed `smoothrom-lxx521` module is warned about, not removed.
* **Downgrade:** uninstall v2.4.1 in KernelSU, reboot, install the previous
  release ZIP, reboot. Backed-up settings are restored on uninstall.
* **Uninstall:** removes only the removed module's overlays, restores settings
  it owns, keeps shared-storage media, and leaves unrelated modules alone.

Full steps and evidence fields: `DEVICE_VALIDATION_CHECKLIST_v2.4.1.md`.

---

## 6. Files

* `SHA256SUMS.txt` — v2.4.1 checksums
* `SHA256SUMS_v2.4.0.txt` — preserved v2.4.0 checksums
* `COMPATIBILITY_REPORT_v2.4.1.md` — matrix, 36-row mapping table, risks
* `DEVICE_VALIDATION_CHECKLIST_v2.4.1.md` — on-device checklist
* `docs/v2.4.1/` — generated palette/UI previews (not device screenshots)
* `lib/srom_lib.sh` — shared runtime library
* `tests/` — static, simulation and lifecycle tests
* `tools/` — asset and preview generators

---

## 7. Superseded releases

* v2.3.0 and v2.3.1 ZIPs were empty/broken (314 B / 205 B). Do not install them.
* v2.4.0 is superseded by v2.4.1 for safety fixes and palette refinement.
  Its sources and checksums remain available at `c0e21d6`.
