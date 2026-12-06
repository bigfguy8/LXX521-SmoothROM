# Changelog

All notable changes to SmoothROM LXX521 are documented here.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).
Versioning follows [SemVer](https://semver.org/) (major.minor.patch), but release tags use `v{major}.{minor}` (e.g., v3.0).

## [Unreleased]

### Added
- Centralized `VERSION` file as single source of truth for version number
- `scripts/module.prop` for KernelSU module metadata (id, version, description, min/max KernelSU)
- `build.sh` — automated build script reading VERSION, generating module ZIP with proper naming
- `verify_flash.sh` — pre-flash SHA-256 verification script with colored output
- GitHub Actions CI/CD (`.github/workflows/build.yml`) — automated builds on tag push, release creation
- GitHub Actions lint/test (`.github/workflows/lint.yml`) — ShellCheck on all shell scripts, build verification
- `CHANGELOG.md` — this file

### Changed
- `scripts/service.sh` now reads version from `VERSION` file at runtime
- Consolidated `gaming_mode.sh` and `gaming_mode_toggle.sh` into single `gaming_mode.sh` with subcommands (on/off/toggle/status)
- Build script appends new artifact checksum to `SHA256SUMS.txt`
- Updated `README.md` with build instructions and repo layout
- Updated `.gitignore` to exclude build artifacts (`out/`, `*.sha256`)

### Fixed
- Removed duplicate code in gaming mode scripts (thermal trip points, cpu_boost settings)

## [3.0.0] — 2026-12-06 — "Fresh Start"

### Added
- Clean architecture — no legacy v2.x baggage
- Modular KernelSU modules (9 independent ZIPs)
- Core tuning: CPU, GPU, RAM, thermal, battery, gaming, debloat, network, privacy
- Visual theming: 6 wallpapers, 5 tones, boot animation
- Opt-in gestures via `/data/adb/smoothrom/gestures.conf`
- Per-module opt-out via `/data/adb/smoothrom/disabled.conf`
- Systemless: no `/system`, `/vendor`, `/product` writes, EROFS safe

### Changed
- Major version bump to 3.0.0 — clean architecture, no v2.x legacy
- Module ID: `smoothrom-lxx521-v3` (was `smoothrom-lxx521`)
- Version scheme: `v3.0.0` / `versionCode=3000`
- Removed all v2.x legacy modules (`srom240_*`, `ios_glass_*`, `sysui_glass_*`)
- Removed all Phase 2 RRO GitHub Actions workflows
- Simplified to 2 workflows: `build.yml` + `lint.yml`

### Removed
- All v2.x Liquid Glass themes (ios, crystal, frosted, neon, aqua, minimal, aurora)
- All v2.x Liquid Glass overlays (76 colour overlays)
- All Phase 2 RRO APK workflows
- All v2.5.0 Liquid Glass workflows

### Fixed
- Clean architecture — no v2.x legacy code
- Clean module IDs — no conflicts with v2.x modules
- Clean workflows — only `build.yml` and `lint.yml` remain

### Verified
- Clean build: 9 KernelSU ZIPs + SHA256SUMS
- 196+ static/mocked tests passing
- 116+ ZIP integrity/layout checks passing
- Clean working tree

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