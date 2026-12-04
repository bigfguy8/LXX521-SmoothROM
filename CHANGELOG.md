# Changelog

All notable changes to SmoothROM LXX521 are documented here.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).
Versioning follows [SemVer](https://semver.org/) (major.minor.patch), but release tags use `v{major}{minor}` (e.g., v2.1).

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

## [2.1] — 2026-12-02

### Added
- Atomic entry-level lock in `service.sh` to prevent KernelSU-Next double-invocation race
- Per-daemon atomic locks in `run_script_once()` with stale lock recovery
- `display_freq_cap.sh` and `privacy_guard.sh` self-locking with EXIT trap cleanup
- `ios-glass-overlay` module — systemless fabricated RRO using `cmd overlay fabricate`
- Recovery decryption patches (TrustKernel TEE) for TWRP/OrangeFox
- 16 TrustKernel blobs SHA-256 verified against stock SW_V13

### Changed
- Rewrote `README.md`, `RELEASE_NOTES.md`, `PC_COMMANDS.txt` in plain language
- `run_script_once()` now uses full-path `pgrep -f` and `ps` fallback for duplicate detection

## [v2.0] — Earlier

### Added
- Initial KernelSU module with ~20 tuning scripts
- Battery, thermal, RAM, gaming, debloat, network, privacy, UI, diagnostics
- `display_freq_cap.sh` — display-aware big-cluster frequency capping
- Debloat list preserving telephony packages
- ZRAM/ZSWAP/KSM configuration
- Persistent logcat, boot analyzer, crash collector, wakelock detector