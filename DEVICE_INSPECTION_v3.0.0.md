# SmoothROM v3.0.0 — On-device inspection

**Date:** 2026-12-07
**Device:** LAVA LXX521 (MediaTek MT6878)
**Firmware:** `LAVA_LXX521_SW_V13_HW_V1.0_20260811`
**Fingerprint:** `LAVA/LXX521/LXX521:15/AP3A.240905.015.A2/260810:user/release-keys`
**Android:** 15 (SDK 35), security patch 2026-08-05
**Root:** KernelSU-Next (`su` → `u:r:ksu:s0`)

## Scope

This inspection was performed from Termux on the live device using read-only
commands. The v3.0.0 candidate was **not installed**, no overlay was fabricated
or enabled, no setting was changed, and the device was not rebooted. The active
v2.9.0 module and its user data were left untouched.

## Installed state

- Active module directory: `/data/adb/modules/smoothrom250-allinone`
- Installed `module.prop`: `id=smoothrom290-allinone`, `version=v2.9.0`,
  `versionCode=2900`
- The directory name and module ID differ, so v3 must remove the old module by
  directory name as well as cover the v2.9 ID.
- v3 state is absent: `/data/adb/smoothrom`,
  `/data/adb/modules/smoothrom300-allinone`, and
  `/cache/smoothrom_v300_allinone.log` do not exist.
- Overlay inventory: 61 enabled `srom290_*` overlays and 112 listed-but-disabled
  `srom280_*` overlays (173 total).
- Current settings: `navigation_mode=2`,
  `theme_customization_overlay_packages={}`.
- `/data/adb/smoothrom/backup` is absent, so there are no v2.9 settings backups
  to adopt on this particular device state.

## Dimension resources

The installed v2.9 code targeted `com.android.systemui:dim/navigation_bar_height`
with an integer overlay type. Lookups against the real firmware show:

| Target package | Resource | Stock value |
|---|---|---|
| `android` | `dimen/navigation_bar_height` | `24.0dip` |
| `android` | `dimen/dialog_corner_radius` | `2.0dip` |
| `com.android.systemui` | `dimen/notification_corner_radius` | `28.0dip` |
| `com.android.systemui` | `dimen/qs_corner_radius` | `28.0dip` |
| `com.android.systemui` | `dimen/volume_dialog_slider_corner_radius` | `21.0dip` |

`com.android.systemui:dim/navigation_bar_height` and
`com.android.systemui:dim/dialog_corner_radius` do not resolve; those dimensions
belong to the framework package. The shipping v3 source now uses the packages
and names above, the `dimen/` type name, and `TYPE_DIMENSION` (`0x05`).
`lockscreen_medialayout_corner_radius` does not exist on this firmware and was
removed from the pack.

The current navigation-bar inset is 72 pixels. At density 480 that is 24dp, the
stock framework value, not the 72dp value defined by the v3 pack. v3 runtime
dimension behavior could not be observed without installing it.

## Firmware resource resolution

All 103 distinct overlay targets were checked read-only with
`cmd overlay lookup`:

- 96 resolve on this firmware.
- 7 colour targets are absent and are skipped by the module:
  - `com.android.systemui:color/battery_status_chip`
  - `com.android.systemui:color/bv_status_bar_battery`
  - `com.android.systemui:color/clock_default_large`
  - `com.android.systemui:color/clock_default_small`
  - `com.android.systemui:color/combined_qs_header`
  - `com.android.systemui:color/global_actions_power_item`
  - `com.android.systemui:color/qs_footer_impl`
- All five dimension targets resolve.

Therefore 101 of the 108 overlay definitions are expected to be fabricated on
this firmware. The documentation and installer now state this explicitly. No
speculative replacement names were introduced because the firmware has no
direct equivalents.

## Disabled overlay listing format

Android 15 on this device prints enabled overlays as `[x]` and disabled overlays
as `---`, not `[ ]`. The v3 prefix-cleanup parser originally matched only
`[x]`/`[ ]`, so disabled legacy or opt-out overlays were skipped. The parser now
accepts all three markers, and the host mock reproduces the `---` format with a
regression check.

## Migration findings

- v3 cleanup prefixes now include `srom280_` and `srom290_`.
- The installer schedules `smoothrom280-allinone` and
  `smoothrom290-allinone` for removal, in addition to the existing v2.4/v2.5
  IDs. The actual `smoothrom250-allinone` directory is already covered.
- Orphaned `srom240_theme`, `srom240_gestures`, `srom280_gestures`, and
  `srom290_gestures` backups are adopted only when the live value still matches
  what the old module applied; redundant duplicates are removed, and
  user-owned values are preserved.
- This device currently has no legacy backup directory, so no adoption would
  occur here; the current `navigation_mode=2` and empty theme package list would
  be preserved as-is.

## Not verified

The following require installing v3.0.0 and rebooting, which was not approved
for this inspection:

- Runtime dimension rendering and SystemUI reload behavior.
- Actual overlay fabrication/enablement on the device.
- KernelSU install migration and old-module removal order.
- Uninstall restoration and rollback behavior.

Host-side simulation, lifecycle, and static checks cover these paths against
mocks only. They are not a substitute for an on-device install test.
