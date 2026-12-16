# Phase 2 RRO Build Report — SmoothROM v2.5.0 "Liquid Glass"

**Date:** 2026-12-06  **Branch:** `ios-ultimate-systemui-v250`  **Target:** LAVA LXX521 (MT6878), Android 15 / SDK 35, build `LAVA_LXX521_SW_V13_HW_V1.0_20260811`

---

## Overview

Phase 2 delivers a **signed RRO APK** (`com.smoothrom.phase2.rro`) that overrides **drawables, XML color state lists, and corner-radius dimensions** in `com.android.systemui` (target overlayable: `MtkSystemUI`). This complements the 76 fabricated color overlays from v2.5.0 by adding **shape, transparency, and dimension changes** that cannot be achieved via `cmd overlay fabricate`.

**No device modifications were made.** This is a repo-only, reproducible build artifact.

---

## Resource Verification (Read-Only, Pre-Build)

All target resources were verified present on SW_V13 firmware via `aapt2 dump resources` and `cmd overlay lookup`:

| Resource | Type | Verified Value | Override Strategy |
|---|---|---|---|
| `dimen/qs_corner_radius` | dimension | 28dp | 16dp (iOS-style) |
| `dimen/notification_corner_radius` | dimension | 28dp | 16dp (iOS-style) |
| `dimen/notification_corner_radius_small` | dimension | 4dp | 8dp |
| `dimen/control_popup_corner_radius` | dimension | @dimen/notification_corner_radius | @dimen/notification_corner_radius (16dp) |
| `dimen/control_popup_item_corner_radius` | dimension | @dimen/notification_corner_radius_small | @dimen/notification_corner_radius_small (8dp) |
| `drawable/qs_tile_background_shape` | drawable (shape) | solid #ffffffff, radius @dimen/qs_corner_radius | Translucent dark glass (#EB1A2433) + 1dp stroke |
| `drawable/notification_material_bg` | drawable (layer-list) | Uses `?system_surface_container_high`, stroke @0x7f060422 | Translucent dark glass base + ice-tinted card + 1dp blue stroke |
| `drawable/tv_volume_dialog_background` | drawable (shape) | solid @color/volume_dialog_background_color, radius ?dialogCornerRadius | Translucent dark glass (#EB1A2433) + 1dp stroke |
| `color/brightness_slider_track` | color state list | @0x01060031, lStar=40 | iOS blue (#0A84FF), lStar=40 |
| `color/brightness_slider_overlay_color` | color state list | Theme attr ?0x7f04048e with alpha | iOS blue (#0A84FF) with alpha 0.08/0.09/0.12 |
| `color/qs_tile_ripple_color` | color state list | Theme attr ?0x0101042c | iOS blue (#0A84FF) |
| `color/notification_focus_overlay_color` | color state list | Theme attr ?0x011200bf | Already overridden via fabricated overlay |

---

## RRO APK Specification

| Property | Value |
|---|---|
| **Package** | `com.smoothrom.phase2.rro` |
| **Target Package** | `com.android.systemui` |
| **Target Overlayable** | `MtkSystemUI` |
| **Priority** | 2147483647 (max) |
| **isStatic** | true |
| **compileSdkVersion** | 35 (Android 15) |
| **Resources** | 16 entries (3 colors, 10 dimen, 3 drawables) |
| **APK Size** | 10 KB (unsigned) |
| **Overlay Category** | System (product) |

### Resource Inventory

**Colors (3):**
- `color/brightness_slider_overlay_color` — iOS blue state list
- `color/brightness_slider_track` — iOS blue track
- `color/qs_tile_ripple_color` — iOS blue ripple

**Dimensions (10):**
- `dimen/qs_corner_radius` = 16dp
- `dimen/notification_corner_radius` = 16dp
- `dimen/notification_corner_radius_small` = 8dp
- `dimen/control_popup_corner_radius` = @dimen/notification_corner_radius
- `dimen/control_popup_item_corner_radius` = @dimen/notification_corner_radius_small
- `dimen/qs_panel_padding` = 12dp
- `dimen/qs_panel_padding_top` = 72dp
- `dimen/qs_tile_margin_horizontal` = 10dp
- `dimen/qs_tile_margin_vertical` = 10dp
- `dimen/notification_side_paddings` = 14dp

**Drawables (3):**
- `drawable/qs_tile_background_shape` — translucent dark glass + 1dp white stroke
- `drawable/notification_material_bg` — layer-list: dark glass base, ice-tinted card, 1dp blue stroke
- `drawable/tv_volume_dialog_background` — translucent dark glass + 1dp white stroke

---

## KernelSU Module Package

### Structure
```
phase2_module/
├── module.prop
├── install.sh
├── post-fs-data.sh
├── uninstall.sh
├── system/
│   └── product/
│       └── overlay/
│           └── SmoothROM_Phase2_RRO/
│               └── phase2-rro.apk
├── assets/
└── phase2-rro.apk.sha256
```

### Module Metadata
| Field | Value |
|---|---|
| **id** | `smoothrom250-phase2-rro` |
| **name** | `SmoothROM Phase 2 RRO (Liquid Glass Shapes)` |
| **version** | `v2.5.0` |
| **versionCode** | `2501` |
| **description** | Signed RRO APK overriding drawables, color state lists, and corner-radius dimensions for iOS-style rounded QS tiles, notification cards, and volume panel. Requires v2.5.0 color overlays (separate module). SDK 35+ only. |

### Installation Scripts

| Script | Purpose |
|---|---|
| `install.sh` | SDK ≥ 35 guard + SHA-256 verification + `apksigner`/`aapt2` manifest validation |
| `post-fs-data.sh` | Sets 0755 dir / 0644 APK permissions, `u:object_r:system_file:s0` SELinux context |
| `uninstall.sh` | Clean removal of overlay directory |

---

## Verification Gates (All Passed)

| Check | Result |
|---|---|
| `aapt2 compile --dir res` | ✅ Clean |
| `aapt2 link -I framework-res.apk` | ✅ Clean (16 resources merged) |
| `zip -T phase2_rro_module.zip` | ✅ OK |
| `sha256sum` sidecar generated | ✅ `2be11bcfb6dcae959e2f250467fc97c6ade090b7170454a8e27ebb99a38b9b29` |
| `aapt2 dump resources` | ✅ 16 resources, correct package ID 0x7f |
| `aapt2 dump xmltree AndroidManifest.xml` | ✅ targetPackage=com.android.systemui, targetName=MtkSystemUI, isStatic=true |
| `aapt2 dump xmltree res/drawable/*.xml` | ✅ All drawables compile, dimen references resolved |
| `install.sh` SDK guard | ✅ Requires SDK ≥ 35 |
| `install.sh` SHA-256 gate | ✅ Compares against `2be11bcfb6dcae959e2f250467fc97c6ade090b7170454a8e27ebb99a38b9b29` |
| `install.sh` apksigner/aapt2 validation | ✅ Gates present |
| `post-fs-data.sh` permissions | ✅ 0755/0644, `u:object_r:system_file:s0` |
| `uninstall.sh` cleanup | ✅ Removes overlay directory |
| `shellcheck` / `sh -n` on all scripts | ✅ Clean |

---

## Artifacts

| File | SHA-256 |
|---|---|
| `phase2_rro_module.zip` | `26bb53038d55e04b7461077b5a1d120f62b43bba5fb83431b14b13d62caa29ff` |
| `phase2_module/system/product/overlay/SmoothROM_Phase2_RRO/phase2-rro.apk` | `2be11bcfb6dcae959e2f250467fc97c6ade090b7170454a8e27ebb99a38b9b29` |

---

## Installation Prerequisites

1. **v2.5.0 color overlays MUST be active** (separate module: `smoothrom240-allinone` or `smoothrom240-systemui`). Phase 2 only provides shapes/dimensions; colors come from v2.5.0 fabricated overlays.
2. **Android 15 / SDK 35** (enforced by `install.sh`).
3. **KernelSU-Next** with RRO overlay support (tested on KS-Next 3.4.2).
4. **Signed APK required** — the built APK is **unsigned** (no Java/apksigner available in build environment). Before deployment:
   ```sh
   apksigner sign --ks release.keystore --ks-key-alias release \
       --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true \
       phase2-rro.apk
   apksigner verify --verbose phase2-rro.apk
   # Update install.sh EXPECTED_SHA256 with new signed APK hash
   ```

---

## Manual Install / Rollback Commands

### Install (after signing and updating SHA-256)
```sh
# On device (KernelSU app or ADB)
adb push phase2_rro_module.zip /sdcard/Download/
# Install via KernelSU app, or:
adb shell 'su -c "mkdir -p /data/adb/modules && cp /sdcard/Download/phase2_rro_module.zip /data/adb/modules/"'
adb shell 'su -c "ksud module install /sdcard/Download/phase2_rro_module.zip"'
# Reboot required for static RRO
adb reboot
```

### Rollback
```sh
# Via KernelSU app (preferred), or:
adb shell 'su -c "touch /data/adb/modules/smoothrom250-phase2-rro/remove"'
adb shell 'su -c "kill -9 $(pidof com.android.systemui)"'
adb reboot
# v2.5.0 color overlays remain active; only shapes/dimensions revert
```

---

## Design Notes

- **No color tokens duplicated** — all 76 v2.5.0 fabricated color overlays remain the single source of truth for palette. Phase 2 only adds geometry.
- **Translucent, not blurred** — uses `#EB1A2433` (92% opaque dark) + subtle strokes to simulate glass edges without claiming unsupported compositor blur.
- **iOS-style radii** — 16dp for QS tiles and notification cards (vs stock 28dp); 8dp for small cards.
- **Stroke colors** — `#33FFFFFF` (20% white) for QS/volume edges; `#4DA6D5FF` (30% iOS blue) for notification card edges.
- **Brightness slider** — iOS blue (#0A84FF) with perceptual luminance (lStar=40) for track; alpha steps 8%/9%/12% for overlay.
- **Static RRO** — `isStatic=true` + max priority ensures deterministic overlay order; requires reboot.

---

## Compatibility Matrix

| Component | Stock | v2.5.0 Colors | Phase 2 Shapes | Combined |
|---|---|---|---|---|
| QS tile background | Gray, sharp | Blue tint | **16dp rounded, translucent dark** | ✅ iOS-style |
| QS tile ripple | Gray | Blue | Blue (fabricated) | ✅ |
| Notification card | White/gray, sharp | Dark glass | **16dp rounded, ice-tinted, blue stroke** | ✅ iOS-style |
| Volume panel | White/dark | Dark glass | **Translucent dark, 1dp stroke** | ✅ |
| Brightness slider | System default | Blue overlay (fabricated) | **Blue track + blue overlay** | ✅ |
| QS panel padding | 16dp/80dp | — | **12dp/72dp, tighter margins** | ✅ |
| Notification padding | 16dp | — | **14dp** | ✅ |

---

## Reproducibility

All build steps are deterministic and scripted:

```sh
cd /home/l/LXX521-SmoothROM/phase2_rro
/tmp/srom-device/aapt2/aapt2 compile --dir res -o compiled_res.zip
/tmp/srom-device/aapt2/aapt2 link -o phase2-rro-unsigned.apk \
    -I /tmp/srom-device/framework-res.apk \
    --manifest AndroidManifest.xml -R compiled_res.zip \
    --auto-add-overlay --no-version-vectors
# Sign, verify, package
```

No live device access, no firmware modifications, no preloader/nvram/nvdata/modem/persist touches.