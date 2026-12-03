# Contributing to SmoothROM LXX521

Thanks for your interest in contributing! This is a small, focused project for a specific device (Lava Play Ultra 5G, `lxx521`). Please read this before submitting PRs.

## Scope

This repo contains:
- **KernelSU module scripts** (`scripts/`) — runtime tuning, debloat, monitoring
- **ios-glass-overlay** (`ios-glass-overlay/`) — systemless fabricated RRO
- **Recovery patches** (`recovery-patches/`) — TrustKernel decryption for TWRP/OrangeFox
- **Build/release tooling** — `build.sh`, `verify_flash.sh`, GitHub Actions

**Not in this repo:** Binary images (ZIPs, IMGs, kernel modules), device trees, kernel sources. Those live on GitHub Releases or separate repos.

## Getting Started

```bash
# Clone
git clone https://github.com/bigfguy8/LXX521-SmoothROM.git
cd LXX521-SmoothROM

# Make a change
# ...

# Test locally (requires shellcheck)
shellcheck scripts/*.sh build.sh verify_flash.sh ios-glass-overlay/*.sh recovery-patches/*.sh

# Build module ZIP
./build.sh

# Verify the built artifact
./verify_flash.sh LXX521_SmoothROM_*_full_features_ksu_module.zip SHA256SUMS.txt
```

## Coding Standards

### Shell Scripts
- Target `/system/bin/sh` (POSIX sh, not bash)
- Use `set -eu` for safety
- Prefer `2>/dev/null || true` over `|| :` for ignored errors
- Use `local` for function variables
- Quote all variable expansions: `"$VAR"`
- Use `$(...)` not backticks
- Functions should be `lower_snake_case`
- Log with timestamps to `/cache/<name>.log`

### Version Management
- Single source of truth: `VERSION` file (integer, e.g., `21`)
- `build.sh` injects version into:
  - `module.prop` (`version=vXX`, `versionCode=XX`)
  - Module ZIP filename (`..._vXX_...`)
  - Internal `VERSION` file in module
- Never hardcode version in scripts — read from `VERSION` at build or runtime

### Module Structure
```
module.zip/
├── module.prop          # KernelSU metadata
├── VERSION              # Version for runtime detection
└── system/bin/
    ├── service.sh       # Entry point (KernelSU runs this)
    └── *.sh             # All other scripts
```

### Atomic Locks
- Use `mkdir` for atomic locks (not `flock`, not files)
- Pattern: `mkdir /data/local/tmp/lock_name 2>/dev/null || exit 0`
- Store PID in lock dir: `echo $$ > /data/local/tmp/lock_name/pid`
- Recover stale locks only if owner PID is dead
- Child process inherits lock via `SMOOTHROM_LOCK_OWNED=1`
- Release on `EXIT INT TERM` trap

## Pull Request Process

1. **Fork** the repo and create a branch: `git checkout -b feat/your-feature`
2. **Make changes** following the standards above
3. **Test locally**: run `shellcheck`, `./build.sh`, `./verify_flash.sh`
4. **Update docs**: `README.md`, `CHANGELOG.md` if user-facing
5. **Commit**: clear message (`feat:`, `fix:`, `docs:`, `chore:` prefixes)
6. **Push** and open PR against `main`

### PR Checklist
- [ ] ShellCheck passes on all modified scripts
- [ ] `./build.sh` succeeds and produces valid ZIP
- [ ] `./verify_flash.sh` passes on the built artifact
- [ ] `module.prop` version matches `VERSION` file
- [ ] `CHANGELOG.md` updated (for user-facing changes)
- [ ] No binary files committed (ZIP, IMG, APK, etc.)

## Release Process

Maintainer only:

```bash
# 1. Update VERSION file
echo 22 > VERSION

# 2. Update CHANGELOG.md with release notes

# 3. Commit and tag
git add VERSION CHANGELOG.md
git commit -m "chore: prepare v22"
git tag v22
git push origin main --tags

# 4. GitHub Actions builds and creates release automatically
#    (or run workflow_dispatch with version input)
```

## Device-Specific Notes

- **Device:** Lava Play Ultra 5G (`lxx521`)
- **SoC:** MediaTek MT6878 (Dimensity 7300)
- **Android:** 15 (API 35), build `AP3A.240905.015.A2`
- **Kernel:** 6.1.115, KMI `android14-6.1`
- **Root:** KernelSU (LKM)
- **System:** EROFS (read-only) — no `/system` writes allowed
- **Bootloader:** Unlocking erases user data
- **Never flash:** `preloader`, `nvram`, `nvdata`, `modem`, `persist`

## Related Repositories

- TWRP/OrangeFox device tree: https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521
- KernelSU kernel: https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521-KernelSU

## Questions?

Open an issue on GitHub. This is a personal project — response times vary.