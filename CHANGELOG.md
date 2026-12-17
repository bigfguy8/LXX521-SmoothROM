# Changelog

All notable changes to SmoothROM LXX521 are documented here.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).
Versioning follows [SemVer](https://semver.org/) (`major.minor.patch`), and
release tags use the same form (e.g., `v3.0.0`).

## [Unreleased] — SmoothROM v3.1.1 release candidate

Release candidate prepared on `release/v3.1.1-rc` from `main` at `a39880f`
and merged into `main`; no `v3.1.1` tag or GitHub release exists yet. The
stable v3.0.1 line remains unchanged, and the published `v3.1.0` pre-release
is not modified.

### Changed
- Version metadata bumped to `3.1.1` / `versionCode=3110` (`VERSION`,
  `modules/all-in-one-v300/module.prop`, `tests/run.sh`, README, and
  release notes).
- `EXPECTED_SHA256`, release notes, and README synced to the v3.1.1
  release-candidate deterministic artifact
  (`efac361d97c7a85a212d9b1e529873160fafc6678463c68e9faf2213a6ab5612`,
  2046822 bytes); the published `v3.1.0` pre-release asset remains
  `70d79998733b894b0cf399e250b94fc5eb9896f568a47f8a6ea596fa44431131`.
- Added a SystemUI restart crash guard in `lib/srom_lib.sh`: tracks restart
  attempts in `sysui-restarts` and writes the module `disable` flag after 3
  restarts within 10 minutes, preventing a boot loop from a bad overlay.
- Repository cleanup: historical reports, checksums, and metadata moved to
  `docs/reports/`, per-version notes to `docs/release-notes/`, legacy
  phase-2 trees to `archive/phase2/` and Termux tooling to
  `archive/termux/`, and root helper scripts to `tools/`; README,
  CONTRIBUTING, and CHANGELOG refreshed.
- Linux CI now runs `tests/ksu_adapter.sh`, `tests/magisk_adapter.sh`, and
  `tests/cross_manager.sh` through `make test-adapters` in both `lint.yml`
  and `build.yml`; the adapter suites now import the real detection function
  from `customize.sh` instead of mirroring it.
  Windows/MSYS remains limited because `[ -x ]` does not reliably report
  `chmod +x` fixture files; README and CONTRIBUTING document this split.
- Repository polish: Makefile help/headers and module banners no longer
  hard-code v3.0.0, README wording matches the merged `main` tree, and
  documentation/count typos were corrected.

### Added
- KernelSU Next adapter (`ksu_adapter.sh`): verifies the `ksud` executable and
  module interface, then falls back gracefully to the systemless path when the
  KernelSU Next interface is unavailable.
- Magisk adapter (`magisk_adapter.sh`): verifies Magisk indicators
  (`/magisk` or `/sbin/.magisk`) and falls back gracefully when absent.
- Shared upgrade/persistence logic (`srom_upgrade.sh`): state save/restore,
  additive media preservation, atomic rollback snapshot and recovery, and
  post-upgrade settings verification for all root platforms. The additive
  media helper is now loaded and used by `service.sh` on every boot.
- Root-platform detection in `customize.sh` with priority
  KernelSU Next > KernelSU > Magisk > none (systemless fallback).

### Fixed
- Magisk detection and adapter now recognize `/sbin/.magisk` directories as
  well as legacy files; adapters no longer claim "interface verification
  complete" when falling back because the platform marker is absent.
- `srom_upgrade.sh` now preserves `=` characters in theme source values,
  talks to `settings` when the shared helper is not loaded, snapshots
  overlays/settings/backups/wallpapers correctly, restores backup directories
  and wallpapers to the right paths, and verifies live or legacy settings.
- SystemUI crash guard reads `SROM_SYSUI_*` override names with fallback to
  the earlier `SROM_SYSIUI_*` spelling; crash-guard behavior is tested.
- Adapter tests expanded for real detection, fallback messaging, state-dir
  isolation, and start/restore/recovery round-trips.

### Verification classification
- Code-verified and simulated on a clean Linux checkout (`make lint`,
  `make build`, `make reproducibility-check`, `make test`,
  `make test-adapters`, `make sums`, `make check`, `make verify-release`),
  with earlier Termux checks for the same scripts.
- **Not device-verified:** no KernelSU Next, KernelSU, or Magisk compatibility
  claim is made without physical LAVA LXX521 hardware testing.

## [3.0.1] — 2026-12-07 — "Fresh Start"

### Fixed
- Boot-time application race: KernelSU-Next can exec `service.sh` before
  system_server serves `cmd overlay` (observed at +3.9 s vs overlay service at
  +7 s). `service.sh` now waits for boot completion before `srom_init`, and
  `srom_init` retries the overlay-service gate for up to ~60 s instead of
  exiting silently
- Removed all five `TYPE_DIMENSION` overrides and the dimension pack: this
  firmware's `cmd overlay fabricate` rejects every encoded type below 16
  ("dataType is out of range of [16, 31]"), so dimension overrides failed
  on-device (all five logged `FAILED dim ...` with that error). Integer-typed
  rewrites were rejected because raw integer values are pixel-interpreted and
  would reintroduce the original v2.9 defect
- Service and uninstall hooks now set `SROM_LOG_FILE` before loading the
  library, so the documented log path is the one actually written

### Changed
- Colour-only module: 103 colour overlay definitions, 96 of which resolve on
  LXX521 SW_V13 (7 absent colour targets are skipped and logged)
- On-device upgrade validated: superseded v2.9 module removed by the
  installer's own marker, settings preserved (`navigation_mode=2`,
  theme package list untouched), dynamic-palette overlays recorded before
  being disabled and restorable on uninstall

## [3.0.0] — 2026-12-07 — "Fresh Start"

### Added
- Single ALL-IN-ONE KernelSU module (`smoothrom300-allinone`)
- 108 overlay definitions (103 colour tints and 5 dimension overrides)
  targeting 103 distinct framework and SystemUI resources; 101 resolve on
  LXX521 SW_V13 and 7 absent colour targets are skipped
- Eight selectable styles: `ios`, `crystal`, `frosted`, `neon`, `aqua`,
  `minimal`, `aurora`, `sunrise`
- SystemUI color tints for notification surfaces, lock screen, Control Center,
  volume HUD, power menu, navigation, dialogs, and battery/charging indicators.
  These are recolors, not new SystemUI features or animations
- Five `TYPE_DIMENSION` overrides: navigation-bar height and notification,
  Quick Settings, dialog, and volume-slider corner radii
- 6 wallpapers, 5 tones, and a boot animation (720×1600, 36 frames, 12 fps)
- Opt-in gestures via `/data/adb/smoothrom/gestures.conf`
- Per-pack opt-out via `/data/adb/smoothrom/disabled.conf`
- Dynamic-palette state recording and restoration on uninstall/palette opt-out
- Systemless operation: no `/system`, `/vendor`, or `/product` writes
- `make lint`, `make build`, `make test`, `make sums`, `make check`,
  `make verify-release`, `make reproducibility-check`, and `make release`
- Deterministic Python ZIP builder with sorted entries, fixed timestamps, and
  normalized modes
- CI lint/build/test artifact verification and a tag/manual release workflow
  with an expected-SHA-256 gate

### Changed
- Major version bump to 3.0.0
- Module ID: `smoothrom300-allinone` (was `smoothrom250-allinone`); the
  installer removes superseded v2.4.x through v2.9.x module IDs
- Version scheme: `v3.0.0` / `versionCode=3000`
- Single release artifact: `LXX521_SmoothROM_v3.0.0_ALL_IN_ONE_KSU.zip`
- Installer now requires Android 15 (SDK 35); Android 16 remains best-effort
- `build.sh` is now a compatibility wrapper around `make build`
- README and release notes describe the single-module layout and distinguish
  color tints from new features

### Removed
- Split v2.x module IDs and their build/release assumptions
- The stale `full_features` build path
- Phase 2 RRO APK workflows

### Fixed
- Restored palette variables that had been commented out, which would have
  fabricated overlays with empty values
- Removed duplicate overlay names and conflicting shared-resource values
- Added `smoothrom250-*`, `smoothrom280-*`, and `smoothrom290-*` to the
  installer migration list, and adopted orphaned v2.8/v2.9 gesture backups
- Added the missing v3.0.0 boot animation asset
- Made `make lint` fail on ShellCheck warnings
- Removed the broken `init_boot` download from the release workflow
- Scoped the source secret scan to shipped files
- Fabricated the five dimension resources as `TYPE_DIMENSION` (`0x05`) with
  correctly encoded dp values instead of `TYPE_STRING` (`0x03`); corrected the
  resource packages and names to the ones present in LXX521 SW_V13
- Recorded and restored dynamic-palette overlay state; dynamic-only changes now
  set `SROM_CHANGED` so SystemUI reloads
- Made clean builds byte-reproducible and added an expected-SHA-256 release gate
- Release workflow now runs tests/checks and uses the checked-in release notes
- Corrected boot-animation fps, Android 16 wording, and feature overclaims
- Scanned copied wallpapers as well as tones for media visibility

### Verified
- `make lint`, `make build`, `make test`, `make sums`, `make check`,
  `make verify-release`, and `make reproducibility-check`
- Two clean builds produce the same SHA-256
- Static metadata, palette completeness, overlay conflict, dimension encoding,
  mocked runtime, and install/upgrade/uninstall/rollback lifecycle checks
- ZIP integrity, module metadata, permissions, embedded library hash, bundled
  assets, checksums, and secret scans

## [2.5.0] — 2026-12-06 — "Liquid Glass"

### Added
- Seven selectable Liquid Glass themes (ios, crystal, frosted, neon, aqua, minimal, aurora) with light/dark variants
- 76 verified colour overlays (44 framework Material 3 palette pairs + 32 SystemUI accents)
- Complete SystemUI coverage: framework palette, notification shade/cards, Control Center, status bar, lock screen, volume, power, brightness, navbar, dialogs
- Seven selectable styles via `/data/adb/smoothrom/style.conf` (ios, crystal, frosted, neon, aqua, minimal, aurora)
- Per-pack opt-out via `/data/adb/smoothrom/disabled.conf`
- Phase 2 RRO APK for drawable/dimension overrides (signed v1+v2+v3, min-sdk 35)

### Changed
- Prefix `srom250_*` for all new overlays (76 total, was 29 `srom240_*`)
- Framework Material 3 palette: 44 light/dark pairs (surfaces, containers, primary/secondary/tertiary, on-colours, outlines)
- Status bar: removed forced clock colour; only network-speed label tinted (clock left to firmware light-bar controller)
- Nav bar: fixed handle colours (dark-on-light, light-on-dark — v2.4.1 was inverted)
- SystemUI restart uses `kill -9` (reliable) instead of `am force-stop` (no-op on this firmware)
- Legacy cleanup: disables `srom240_*`, `srom241_*`, `ios_glass_*`, `sysui_glass_*` on first run
- Dynamic palette: disables `com.android.systemui:neutral/accent/dynamic` for deterministic static palette
- New packs: palette, notifications, volume, power, brightness, navbar, dialogs
- Phase 2 RRO APK: signed v1+v2+v3, min-sdk 35, targets `com.android.systemui` / `MtkSystemUI`

### Removed
- Phase 2 RRO GitHub Actions workflows (moved to local build + manual flash)
- All `sign-phase2-rro*` workflows removed from repo

### Fixed
- Status bar clock: firmware light-bar controller now works correctly (v2.4.1 forced `#F2F7FF` broke light mode)
- Nav handle colours: v2.4.1 had dark handle on dark surfaces (invisible); now dark-on-light, light-on-dark
- Dynamic palette: `com.android.systemui:neutral/accent/dynamic` disabled so static palette is deterministic
- Legacy overlays: `srom240_*`, `srom241_*`, `ios_glass_*`, `sysui_glass_*` disabled on first run

### Verified
- 76/76 `srom250_*` overlays active on device
- Dynamic palette overlays (`neutral`, `accent`, `dynamic`) disabled
- Theme source cleared (`{}`)
- SystemUI healthy after `kill -9` restart
- 196+ static/mocked tests passing
- 116+ ZIP integrity/layout checks passing

## [2.4.1] — 2026-12-04 — "Device Validation & Refinement"

... (previous entries preserved)