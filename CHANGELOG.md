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

## [2.1.3] — 2026-12-04

### Added
- Android 16 (SDK 36+) support alongside Android 15 (SDK 35). New shared helper `scripts/sdk_compat.sh` detects `ro.build.version.sdk` once in `service.sh`, exports `SMOOTHROM_SDK` / `SMOOTHROM_SDK36` to all child scripts, and re-detects on direct launch.

### Changed / Guarded
- `display_freq_cap.sh`: capability-based cpufreq policy discovery (prefers `policy4`, falls back to any usable `policy*`) instead of hardcoding `policy4`; dual wakefulness detection (`dumpsys power` → `dumpsys display` on SDK 36+), with safe default AWAKE so the cluster is never left capped when neither is readable.
- `privacy_guard.sh`: deprecated sensor settings keys only applied on SDK < 36; appops guard unchanged.
- `debloat.sh`, `network_privacy.sh`: deprecated settings keys (`device_config_ready`, `send_action_app_error`, `usage_stats_enabled`, `backup_enabled`, `secure location_mode`) skipped on SDK 36+.
- `ios-glass-overlay/service.sh`: overlay-service availability probe, `--user 0` enable fallback on SDK 36+, SDK-aware logging. Overlay module carries its own `sdk_compat.sh`.
- `check_smoothrom.sh`: reports SDK/release and guards overlay check when the overlay service is unavailable.
- Module version stays `v2.1` / `versionCode=210`; ZIP checksum `74c99b7757cbc7068dacdf4693466c890f857dc76245eabb20c6b1b166b7745c`.

### Verified
- On SDK 35 (real device): all daemons, lock PIDs, four `[x]` overlays, logs with `SDK=35` — unchanged behavior.
- SDK 36 simulated in isolation: helper reports `Android16/SDK36`, `smoothrom_is_a16` true, policy discovery OK, overlay enable uses `--user 0`.

## [2.1.2] — 2026-12-04

### Fixed
- `VERSION_FILE="$MODDIR/../VERSION"` → `"$MODDIR/VERSION"` — the old path resolved to `/data/adb/modules/VERSION` (nonexistent), so the runtime version always fell back to the hardcoded string instead of reading the module's own `VERSION` file
- `INT`/`TERM` traps in `service.sh`, `privacy_guard.sh` and `display_freq_cap.sh` now **exit** after cleanup. Previously the trap deleted the lock dir but the daemon kept running (zombie-with-no-lock), so a later `service.sh` invocation could start a duplicate instance
- Removed the conflicting `smoothrom-v21` module from the device; only `smoothrom-lxx521` (id) remains
- Corrected ZIP checksum: `02365c4adaf83880413a9207462cea77f6d8323550189be658fb73ede696c899`

### Verified on device (su -c)
- Single SmoothROM module entry; no duplicate/conflicting module dirs
- Daemons running with lock dirs whose PIDs match live processes
- Four `ios_glass` overlays `[x]`
- SIGTERM test: lock removed **and** process exits

## [2.1.1] — 2026-12-04

### Fixed
- `build.sh` now copies `service.sh` to the module root — the v2.1 ZIP only had it in `system/bin`, so KernelSU never started the module's daemons (module installed but did nothing)
- `privacy_guard.sh` now waits on its single clipboard loop so the atomic mkdir lock lives for the whole daemon lifetime; removed the duplicate loop that allowed a second instance after the EXIT trap removed the lock
- Stale-lock cleanup step (`rm -rf /data/local/tmp/smoothrom_*.lock`) documented in README/PC_COMMANDS for upgrades from v21
- Corrected `SHA256SUMS.txt` entry for the working v2.1 module ZIP: `4fade849a1ca81138c84b4d3de72ba555e24bbac6d67f01291a9ce85b924baa8`
- `ios-glass-overlay/module.prop` support URL points to the real repo (`LXX521-SmoothROM`)

### Verified on device (LXX521, KernelSU-Next)
- Module `smoothrom-lxx521` active with `version=v2.1` / `versionCode=210`
- Root `service.sh` running; both daemon lock dirs present with matching PIDs
- One `privacy_guard.sh` daemon + its clipboard child (no duplicate daemon)
- Four `ios_glass` overlays `[x]`, telephony intact, clean `display_freq_cap.log`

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