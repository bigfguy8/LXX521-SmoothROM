# SmoothROM v2.4.0 — iOS Experience Edition
## Integration & Verification Audit

**Date:** 2026-12-06
**Branch:** `ios-experience-edition` (created from `v2.3.1-polish`)
**Repository state:** working tree containing the v2.4.0 sources, tests and release artifacts
**Device target:** Lava Play Ultra 5G (`LXX521`, MT6878)
**Scope:** full optional iOS-inspired customization ecosystem, one ALL-IN-ONE
KernelSU ZIP plus eight individually removable modules.

---

## 1. Branch and release preservation

| Item | Status |
|---|---|
| New branch `ios-experience-edition` | Created from `v2.3.1-polish` |
| `main`, `fix-all-safety`, `overlay-artifacts-upgrade`, `systemui-ultimate-upgrade`, `v2.3.1-polish` | Untouched |
| Tags `v2.2.1`, `v2.2.2-full`, `v2.2.3-fix`, `v2.2.3-full` | Untouched |
| Previous module sources (`modules/smoothrom`, `liquid-glass`, `ios-glass`, `glass-bundle`, `all-in-one`) | Untouched |
| v2.2.4 ALL-IN-ONE reference ZIP used for rollback testing | Kept in `modules/all-in-one/` |

The v2.3.x release ZIPs are **not** valid releases: v2.3.0 was 314 bytes with
only empty `system/` directories and v2.3.1 was 205 bytes with only a 35-byte
`service.sh`. Both are superseded. A superseded notice is added to their audit
documents.

---

## 2. Build and artifact verification

Commands executed exactly as documented:

```sh
make clean
make build
make test
make check
make sums
```

Result: **exit 0** for every stage.

| Stage | Result |
|---|---|
| `make build` | 9 ZIPs + 9 `.sha256` sidecars |
| `make test` | 191 checks passed (static + runtime simulation + lifecycle) |
| `make check` | 116 artifact checks passed |
| `make sums` | `SHA256SUMS.txt` covers 9/9 ZIPs and verifies |

### 2.1 Release artifacts

| ZIP | Size | SHA-256 |
|---|---|---|
| `LXX521_SmoothROM_v2.4.0_ALL_IN_ONE_KSU.zip` | 1.8 MB | `62bb883146679a16107b7c5802f668f6320aba3be004910ca18aea4a37eebd6a` |
| `LXX521_SmoothROM_v2.4.0_SystemUI_Ultimate_KSU.zip` | 8 KB | `38a7240e16a394dda259c530e200fb3fe09599685deab1576a8ea87c050ec5d0` |
| `LXX521_SmoothROM_v2.4.0_iOS_LockScreen_KSU.zip` | 8 KB | `50f77c2bc9f22cd069d8b05cc17bb60ac3e703a1f85a70bf9936bfd7c362d224` |
| `LXX521_SmoothROM_v2.4.0_iOS_StatusBar_KSU.zip` | 8 KB | `171a9df6bab86e51ee5dbb438a79f0fb9643bebb2835eb423ca83e17acdf0b9a` |
| `LXX521_SmoothROM_v2.4.0_iOS_ControlCenter_KSU.zip` | 8 KB | `0ae74b837aedf74c07a9b08b5bad140db0fe4009b618d25e3cdb0ba25559242b` |
| `LXX521_SmoothROM_v2.4.0_iOS_Battery_KSU.zip` | 8 KB | `639356d3bd6bbd9dc4079d7e2816418a9d88636a128847f0f4dea057e4098bca` |
| `LXX521_SmoothROM_v2.4.0_iOS_Visual_Assets_KSU.zip` | 374 KB | `b4dcc47d95bd098466f669db7c1d1637552233e71ef1594a8ab512ce149dfe3c` |
| `LXX521_SmoothROM_v2.4.0_iOS_Sounds_BootAnimation_KSU.zip` | 1.4 MB | `a0d4bc5b69b18e079a30e06e9cda59afa9bbc4803338f197805cb62ab755eec8` |
| `LXX521_SmoothROM_v2.4.0_iOS_Gestures_KSU.zip` | 9 KB | `95480b00b49a3c92b1ae6eb9fbad25de6433c1bde2d8956bb7fffe4defac96e5` |

### 2.2 Package layout

Verified for every ZIP:

* `module.prop` present, `version=v2.4.0`, `versionCode=2400`
* `service.sh`, `customize.sh`, `uninstall.sh` present and executable
* `system/bin/srom_lib.sh` present and executable
* no absolute paths, no `..`, no `.git`, no stale `out/`
* `zip -T` clean; SHA-256 sidecar matches

This directly addresses the v2.3.x failure mode (directory entries named like
files and missing scripts).

---

## 3. Module and overlay inventory

All overlays use the `srom240_` namespace. Individual modules and the
ALL-IN-ONE build call the **same** pack functions, so installing both cannot
create two overlays for one resource.

| Module id | Pack function | Overlays |
|---|---|---|
| `smoothrom240-systemui` | `srom_pack_systemui` | 11 (5 SystemUI + 6 framework) |
| `smoothrom240-lockscreen` | `srom_pack_lockscreen` | 9 |
| `smoothrom240-statusbar` | `srom_pack_statusbar` | 4 |
| `smoothrom240-controlcenter` | `srom_pack_controlcenter` | 6 |
| `smoothrom240-battery` | `srom_pack_battery` | 6 |
| `smoothrom240-allinone` | `srom_pack_all` | 36 |
| `smoothrom240-visual` | — (media assets) | 0 |
| `smoothrom240-soundanim` | — (media assets) | 0 |
| `smoothrom240-gestures` | — (opt-in settings) | 0 |

`make test` parses the library and fails if:

* two names map to the same package/resource, or one name maps to two resources;
* a colour is not a valid `0x…` literal;
* an overlay name lacks the `srom240_` prefix;
* a module calls an undefined pack/helper function.

Current result: **36 overlays, 0 conflicts, 0 undefined calls**.

### 3.1 Legacy conflict handling

Legacy v2.2.x overlays (`ios_glass_*`, `sysui_glass_*`) target some of the same
resources with different names. The library therefore disables those prefixes
before every pack (`srom_cleanup_legacy`). The installer also schedules removal
of superseded pure-visual modules:

* `smoothrom-glass-bundle`
* `ios-glass-overlay`
* `systemui-liquid-glass`
* `smoothrom_v230_systemui`, `smoothrom_v231_systemui` (broken test ids)

The mixed `smoothrom-lxx521` module is **not** auto-removed because it also
contains kernel/thermal tuning. The installer prints an explicit warning; its
overlays are still neutralised at boot.

The runtime simulation seeds a legacy overlay and asserts it is disabled after
the v2.4.0 pack runs.

---

## 4. Safety audit

### 4.1 Guardrails checked statically

`make test` fails on any of the following in `lib/` or the v2.4.0 modules:

```
mount -o rw / mount -o remount, setenforce, magiskpolicy, resetprop,
dd if=, mkfs, fastboot, rm -rf /system|/vendor|/product, > /system/
```

Result: **no matches**. All modules are colour-overlay / settings / shared
storage operations only.

### 4.2 Data written, and how it is reversed

| Target | Reason | Backup / reversal |
|---|---|---|
| Runtime RRO state via `cmd overlay` | Apply colours | `uninstall.sh` disables `srom240_*` and removes only `com.android.shell-<name>-*` cache entries |
| `secure theme_customization_overlay_packages` | Clear wallpaper-derived palette **only when it contains `home_wallpaper`** | Original backed up as `srom240_theme`; restored on uninstall |
| `secure navigation_mode` (and any user-listed `secure:` keys) | Opt-in gestures only | Each value backed up under `/data/adb/smoothrom/backup/`; restored on uninstall |
| `/sdcard/Pictures/SmoothROM/Wallpapers/` | New wallpaper copies | Additive; existing files skipped; never deleted by the module |
| `/sdcard/Ringtones`, `Notifications`, `Alarms` | New tone copies | Additive; existing files skipped; never deleted |
| `/cache/smoothrom_v240_*.log` | Diagnostics | Size-capped, one rotation |
| `/data/adb/smoothrom/` | Gesture/theme backups | Removed when restored |
| `/data/local/tmp/srom240_*.pid` | Single-instance guard | Removed by `trap` on exit |

No firmware partition is mounted read-write, no SELinux state is changed, no
security feature is disabled, and no user file is deleted.

### 4.3 Gestures remain opt-in

The shipped sample contains `ENABLE=0`. The service does nothing unless the
user sets `ENABLE=1`. This is enforced in the library and asserted by both the
static suite and the simulation.

---

## 5. Runtime verification (mocked Android)

`tests/simulate.sh` mocks `cmd overlay`, `settings`, `getprop` and `am` and
sources the real `lib/srom_lib.sh`.

| Check | Result |
|---|---|
| First `srom_pack_all` | 36 overlays fabricated, 36 enabled |
| Second run | 0 new overlays (idempotent) |
| Legacy `ios_glass_*` overlay | disabled |
| Resource absent on firmware | `srom_sysui` returns 0, no overlay created |
| Prefix cleanup | 4 status-bar overlays removed, 32 others untouched |
| Gestures `ENABLE=0` | settings untouched |
| Gestures `ENABLE=1` | `navigation_mode=2`, original `1` backed up |
| Restore | `navigation_mode=1`, backup removed |
| Theme source | `{}` after pack, original backed up, restored |

Result: **17/17 checks passed**.

---

## 6. Lifecycle verification

`tests/lifecycle.sh` runs the **actual release ZIPs** in a sandbox with mocked
Android services and a temporary module/config/shared-storage root.
`SMOOTHROM_MODULES_DIR`, `SROM_STATE_DIR`, `SROM_SDCARD` and `SROM_LOG_FILE`
exist only to make the scripts testable; their defaults are the real device
paths.

| Stage | Checks | Result |
|---|---|---|
| **Install** | `customize.sh` exit 0; stale v2.3.x scheduled for removal; v2.2.4 module untouched; gesture config seeded disabled; service exit 0; 36 overlays; 6 wallpapers; 5 tones; boot animation staged; gestures untouched | Pass |
| **Upgrade** | Individual lock-screen module installs over ALL-IN-ONE; overlay count unchanged (shared names are idempotent); all overlays remain enabled | Pass |
| **Uninstall** | Opt-in gesture applied first; uninstall exit 0; all `srom240_*` overlays disabled; gesture and theme settings restored; wallpapers and tones kept | Pass |
| **Rollback** | v2.2.4 `service.sh` runs; 18 legacy overlays enabled; v2.4.0 overlays remain disabled | Pass |

Result: **26/26 checks passed**.
The only modification to the v2.2.4 script is redirecting its hard-coded
`/data/local/tmp` lock file into the sandbox; behaviour is otherwise unchanged.

The lifecycle test proves install, upgrade, uninstall, rollback, and resource
conflict behaviour at the script level. It does **not** prove visual output on
a physical device.

---

## 7. Firmware resource verification

No LXX521 firmware dump is available in this environment, so resource names
cannot be statically confirmed against the real APK. Instead:

1. Before fabricating, `srom_resource_exists` runs
   `cmd overlay lookup <package> <resource>`.
2. Missing resources are logged as `skip <name> (... absent on this firmware)`
   and the service continues.
3. If `cmd overlay lookup` is unsupported, the code falls back to attempting
   `cmd overlay fabricate`; a failure is logged and is a safe no-op.

This satisfies “verify resources against actual LXX521 firmware” **at runtime**
without inventing resource names as guaranteed. The compatibility report lists
every resource and its fallback behaviour.

---

## 8. Requirement traceability

| Requirement | Delivered in | Evidence |
|---|---|---|
| iOS icon-pack integration | `smoothrom240-visual/assets/icons/README.md` | Launcher-owned; documented, no system claim |
| Lock-screen customization | `srom_pack_lockscreen` | 9 gated overlays; simulation/lifecycle |
| Home-screen / widget styling | framework palette in `srom_pack_systemui` + wallpapers | 6 framework colours + 6 wallpapers |
| Advanced QS customization | `srom_pack_controlcenter` | 6 gated overlays |
| Wallpaper collection | `smoothrom240-visual` | 6 original 1080×2400 JPEGs, copied to storage |
| Optional system sounds | `smoothrom240-soundanim` | 5 original OGG tones, user-selectable |
| Optional boot animation | `smoothrom240-soundanim` | Original 720×1600 `bootanimation.zip` |
| Typography / fonts | `install-fonts.sh` + README | Refuses without a matching `fonts.xml` |
| Gesture customization | `srom_gesture_config` | Opt-in, backed up, restored |
| Battery / charging visuals | `srom_pack_battery` | 6 gated overlays |
| One ALL-IN-ONE package | `smoothrom240-allinone` | 36 overlays + all assets |
| Individually removable modules | 8 separate ZIPs | Each has `uninstall.sh`; lifecycle test |
| Systemless / EROFS safe | library design | No remount of firmware partitions |
| Backup before user-data change | settings backup layer | Theme + gesture restore tests |
| Unified ZIP, modules, checksums, docs | repository root | 9 ZIPs, `SHA256SUMS.txt`, this audit, release notes, compatibility report |

---

## 9. Corrections to previous releases

* v2.3.0 ZIP (314 B) contained only empty `system/` directories.
* v2.3.1 ZIP (205 B) contained only a 35-byte `service.sh`.
* The v2.3.1 audit’s “ZIP verified” claim reflected checksum integrity, not
  package completeness. It is corrected here and marked superseded.
* v2.4.0 rebuilds the SystemUI palette from source and adds real lifecycle tests.

---

## 10. Residual risks / intentionally untested

| Risk | Mitigation / status |
|---|---|
| Resource names differ on a firmware build | Runtime `cmd overlay lookup` gating; absent resources skipped |
| Visual result differs from the intended palette | Not claimed; requires on-device screenshots to assess |
| `cmd overlay fabricate` unavailable/restricted | Service logs and exits without changes |
| Boot animation not applied | Requires KernelSU systemless overlay for `/system`; ZIP stays inert otherwise |
| SDK 36 `--user 0` behaviour | Code path implemented, **not device-tested** |
| User-supplied `fonts.xml` is wrong | Installer refuses without one; a bad user-provided file can still affect boot. Documented. |
| Launcher/icon-pack differences | Launcher feature; documented, no system modification |
| Mixed legacy `smoothrom-lxx521` left installed | Legacy overlays disabled at boot; installer warns; tuning scripts keep running |
| Theme restore order with several modules | Cosmetically self-heals on next boot; no permanent loss |

**No physical-device installation, visual test, or performance measurement was
performed. No such claim is made.**

---

## 11. Reproduce

```sh
make clean
make build
make test        # static + simulation + lifecycle
make sums
make check
```

Artifacts and checksums are written to the repository root.
