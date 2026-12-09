# Phase 8 — Physical Device Validation (SmoothROM v3.1.0 development)

Date: 2026-12-08 · Classification key: **DEVICE-VERIFIED** (physical,
evidence below) / **SIMULATED** (Termux) / **BLOCKED** (environment not
available; never substituted).

## Device identification (on-device, physical handset)

| Item | Value |
|---|---|
| Model | LAVA LXX521 (`ro.product.model` = `LAVA LXX521`) |
| Firmware | SW_V13 (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`) |
| Android / SDK | 15 / 35 |
| Build fingerprint | `LAVA/LXX521/LXX521:15/AP3A.240905.015.A2/260810:user/release-keys` |
| Kernel | `6.1.115-android14-11-g6b18f0b574ab-ab12901745` aarch64 |
| Active root manager | **KernelSU Next** `com.rifsxd.ksunext` v3.4.2 (versionCode 33355); `ksud 3.4.2 (uapi: 5)`; root context `u:r:ksu:s0` |
| ADB transport | **BLOCKED** — the Termux-bundled `adb` script fails with a syntax error (line 37) for every invocation. Identification above was captured directly on the handset via `getprop`/root shell instead. |
| Storage | `/data` 107G total, 68G available before testing |

Real `/data/adb` layout (hardware-confirmed): `ksud` binary at
`/data/adb/ksud`; logs at `/data/adb/ksu/log/logcat.log`; manager bins in
`/data/adb/ksu/bin/`; modules in `/data/adb/modules/`, staging in
`/data/adb/modules_update/`. Stale Magisk files from a previous install
exist under `/data/adb/magisk/` (and `magisk.db`) but Magisk is **not**
the active manager and `/magisk` does not exist.

## Hardware-specific investigations

1. **Detection paths — CONFIRMED, one bug found and fixed.**
   `ksud` stages installs to `/data/adb/modules_update/<id>`, so
   `$MODPATH/../../ksud` resolves to `/data/adb/ksud` ✓. The originally
   coded `$MODPATH/../../../ksud` resolved to `/data/ksud` and could
   never match; fixed to `../../` in `customize.sh`, `ksu_adapter.sh`,
   and both adapter test suites (commit `9b12c24`). Post-fix install
   log shows `[srom] detected KernelSU Next platform` on hardware.
2. **`$MODPATH/../` assumptions** — same depth for `modules/<id>` and
   `modules_update/<id>` (both directly under `/data/adb`), so `../../`
   is correct for installer and installed layouts.
3. **`/magisk` creation — CONFIRMED inappropriate, removed.**
   `/magisk` is absent on this KernelSU Next device; the Magisk
   adapter's unconditional `mkdir -p /magisk` was removed. Post-test
   check: `/magisk` and `/sbin/.magisk` still absent ✓.
4. **Uninstall cleanup vs unrelated modules — CONFIRMED safe.**
   After uninstall+reboot, `rezygisk`, `tricky_store`, and
   `zygisk_lsposed` remained installed and listed; only SmoothROM was
   removed.
5. **Recovery after failed/interrupted install** — not triggered (all
   installs exited 0). Rollback path exercised instead (below).
   Pre-test backup of `/data/adb/smoothrom` + installed module taken
   (55.6 MB tarball, SHA-256 `688b9369…8465799`, retained on-device in
   `recovered-external-artifacts/device-evidence/phase8-evidence/`).

## Test matrix

| Test | KernelSU Next v3.4.2 | KernelSU (standard) | Magisk |
|---|---|---|---|
| Manager detection | **DEVICE-VERIFIED** — `[srom] detected KernelSU Next platform` in install log | BLOCKED — not the active manager on this device; switching managers was not attempted | BLOCKED — not active (stale files only); switching managers was not attempted |
| Installation | **DEVICE-VERIFIED** — `ksud module install` v3.1.0 ZIP exit 0, adapter verification lines present | BLOCKED (as above) | BLOCKED (as above) |
| Upgrade | **DEVICE-VERIFIED** — v3.0.0 (pre-installed) → v3.1.0, `navigation_mode=2` preserved, 96 overlays | BLOCKED | BLOCKED |
| Rollback | **DEVICE-VERIFIED** — v3.1.0 → stable v3.0.1 reinstall exit 0, settings/overlays preserved (twice) | BLOCKED | BLOCKED |
| Uninstallation | **DEVICE-VERIFIED** — `ksud module uninstall` + reboot: module dir removed, 0 srom300 overlays, settings intact | BLOCKED | BLOCKED |
| Cleanup verification | **DEVICE-VERIFIED** — `modules_update` empty, no staging leftovers, unrelated modules intact, `/magisk` never created | BLOCKED | BLOCKED |
| Reboot verification | **DEVICE-VERIFIED** — 4 physical reboots; `ksud` execs `service.sh` ~7 s post-boot (logcat), 96 overlays enabled, boot_completed=1 | BLOCKED | BLOCKED |

Sequence executed on hardware: backup → install v3.1.0 (upgrade) →
reboot → rollback to v3.0.1 → uninstall → reboot (removal verified) →
reinstall v3.1.0 → reboot (ran ~2 h06 m in normal use) → final
rollback to stable v3.0.1 → reboot. **Leave-behind state: stable
v3.0.1 installed and boot-verified; device unchanged otherwise.**
No boot/partition/root-manager problems occurred at any point;
`v3.0.0`/`v3.0.1` tags untouched; no v3.1.0 tag or release created.

## Evidence (retained in the repository at
`recovered-external-artifacts/device-evidence/phase8-evidence/`)

SHA-256 of key artifacts: pre-state `f0e0913c…20d5d4b`; install logs
`d0abdda7…f4e7` (identical for both v3.1.0 installs); rollback logs
`b2a4104b…a0d27c` (identical both times); uninstall `1cca166b…71cfc`;
post-uninstall reboot capture `e3b9a625…cfc2bb`; final post-reboot
capture `6863c331…721ec85`; pre-test backup `688b9369…8465799`.

## Acceptance assessment

The acceptance criterion "all three root-manager environments
physically validated" is **not met**: only KernelSU Next could be
validated on this handset. **SmoothROM v3.1.0 is therefore not yet
recommended for stable release.** KernelSU (standard) and Magisk rows
remain BLOCKED until tested in their own real installation
environments. The KernelSU Next column is DEVICE-VERIFIED as above.
