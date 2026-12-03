# SmoothROM v21 — LXX521

This is a small unofficial project for the **Lava Play Ultra 5G** — codename
`lxx521`, MediaTek MT6878 (Dimensity 7300), Android 15, KernelSU.

The phone's system partition is read-only EROFS, so nothing here writes to
`/system`. Root is KernelSU and all the tuning runs as a module under
`/data/adb`. The ROM packages are repacked from genuine stock **SW_V13**
images; the module itself doesn't touch any partition.

- **This repo:** https://github.com/bigfguy8/LXX521-SmoothROM
- **TWRP / OrangeFox tree:** https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521
- **KernelSU root project:** https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521-KernelSU

## The device and the ground rules

| | |
|---|---|
| Device | Lava Play Ultra 5G |
| Codename | `lxx521` |
| Chip | MediaTek MT6878 (Dimensity 7300) |
| Android | 15 (API 35), build `AP3A.240905.015.A2` |
| Kernel | `6.1.115-android14-11-g6b18f0b574ab` |
| Root | KernelSU (LKM, KMI `android14-6.1`) |
| Stock base | SW_V13 — `LAVA_LXX521_SW_V13_HW_V1.0_20260811` |
| System | EROFS, read-only |

The line we don't cross: no `/system` writes, no relocking the bootloader, no
touching `persist`, `nvram`, `modem` or `nvdata`. The "Full ROM" ZIP just puts
the stock partitions back verbatim so a bad state can be recovered.

## What's in the box

Everything binary lives on GitHub Releases, not in Git. This repo holds the
scripts, patches, docs and checksums.

| ZIP | What it's for | Size |
|-----|---------------|------|
| `LXX521_SmoothROM_20261202_fixed_v21.zip` | Full ROM — 7 stock partitions plus the mods | 45 MB |
| `LXX521_SmoothROM_20261202_v21_all_in_one.zip` | Figures out KernelSU / Magisk / recovery on its own | 45 MB |
| `LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip` | OTA-safe, no partition images | 12 KB |
| `LXX521_SmoothROM_20261202_v21_root_module.zip` | Plain root module | 13 KB |
| `LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip` | The full-feature KernelSU module | 16 KB |
| `LXX521_Stock_Rollback_20261202.zip` | Emergency rollback — 7 stock partitions | 45 MB |

There's also a test recovery image, `LXX521_test_recovery_20261203.img`
(SHA-256 `ecc14a2181c93457757bec72214afae33a7fdab411bb00f416903d5e7f99026c`).
It was built to prove the ramdisk patches work. It was never flashed and isn't
a flashing recommendation.

## Checksums — please use them

`SHA256SUMS.txt` has the authoritative hashes for the six release ZIPs. Run it
before you flash anything:

```bash
sha256sum -c SHA256SUMS.txt     # Termux / Git Bash — all six should say OK
```

On Windows PowerShell:

```powershell
certutil -hashfile LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip SHA256
```

| ZIP | SHA-256 |
|-----|---------|
| fixed_v21 | `3d1f259d837d217d56adff73412b1a7a980add29e232c630c56e6b614b3d0127` |
| all_in_one | `4b6fec71843a22a3708dc6b832e5bba481de16b482eb93f7eded5e5ab5c61532` |
| universal_ota_safe | `1e95cd5b3744a4b81b7f64ee1678ac1b112005e73648883e6b6ac0d761fd112e` |
| root_module | `022afd11e056c1ddc689ec1a8f6706f3eb1af9360e38f01492ef7cf06b2a0fdd` |
| FULL_FEATURES_KSU_module | `252199ede0583928278edc71b218979ec297d75bd94abebf54572acd4c70f7fa` |
| Stock_Rollback | `584c107eca9b5502b4938e4041916e950bc7564c0081cfcad463302f868fbf53` |

## The KernelSU module

The module runs its scripts straight out of
`/data/adb/modules/smoothrom-v21/system/bin/`. It doesn't depend on anything
magic-mounted into `/system/bin`. `service.sh` waits for the boot to finish
(`sys.boot_completed=1`) before starting the daemons.

### display_freq_cap.sh

This one saves battery when the screen is off. It caps the big cluster
(`policy4/scaling_max_freq`) at **1.5 GHz** while the display is OFF or DOZE,
and puts it back to the stock **2.5 GHz** when the screen wakes. There's an
exit trap, so if the daemon gets killed the clock goes back to stock — no
stuck cap.

State changes are logged to `/cache/display_freq_cap.log`.

### run_script_once()

A couple of these daemons must never run twice. KernelSU-Next can fire the
services stage twice at boot (`on nonencrypted` and
`on property:vold.decrypt=trigger_restart_framework`), so `service.sh` first
takes an entry-level atomic `mkdir` lock at
`/data/local/tmp/smoothrom_service.lock`; a concurrent second run exits
immediately.

`run_script_once()` then uses an atomic `mkdir` lock per daemon
(`/data/local/tmp/smoothrom_<name>.lock`) before launching, and hands that
lock to the child, which releases it on EXIT. The older full-path checks are
kept as a fallback for daemons started without the lock:

1. A PID lockfile (`/data/local/tmp/smoothrom_<name>.pid`) — the PID has to be
   alive **and** `/proc/<pid>/cmdline` has to contain the exact script path.
2. `pgrep -f` matched against the full path, not just a bare name.
3. A `ps -A -o args | grep -F "$script_path"` fallback for when pgrep isn't
   around.

A stale lock is recovered only when its recorded owner PID is gone. This
closes the race that allowed duplicate `privacy_guard.sh` instances.

### The rest of the scripts

About twenty of them: battery health, thermal guard, RAM management, gaming
mode, debloat, network tweaks, privacy, UI bits, and diagnostics (boot
analyzer, crash collector, wakelock detector, persistent logcat). The debloat
list deliberately leaves the telephony packages alone. Logs land under
`/cache/`.

## ios-glass-overlay

A standalone, systemless module that adds the translucent iOS-style tint.
It uses Android 15's fabricated-overlay API — `cmd overlay fabricate` — so
there's no APK and no `/system` writes. The resource values actually change
at runtime.

The four overlays are `ios_glass_surface`, `ios_glass_surface2`,
`ios_glass_accent` and `ios_glass_bg`, tinting framework colors to
`#ff101418`, `#ff151a1f`, `#ff0a84ff` and `#ff080b0e`.

- Same kind of single-instance guard as the main module: PID lockfile at
  `/data/local/tmp/ios_glass_overlay.pid` plus a full-path cmdline check.
- `uninstall.sh` disables the overlays, clears the `.frro`/idmap files out of
  `/data/resource-cache/`, and removes the lockfile.
- Everything is logged to `/cache/ios_glass_overlay.log`.

On the phone we checked it after a reboot: all four overlays show `[x]`
enabled, the lookups return the new colors, a second launch skips itself, and
removal cleans up. The source scripts are in `ios-glass-overlay/` here; the
ZIP (`ios-glass-overlay-1.0.zip`) lives on GitHub Releases and is ignored by
Git.

## Recovery decryption (recovery-patches/)

These patches are for custom TWRP / OrangeFox builds dealing with Android 15
file-based encryption. They go into the recovery ramdisk, before
`Decrypt_Data()` in `partitionmanager.cpp`.

- **Patch A** — `prepdecrypt.sh`: adds `set -eu`, a PID lockfile, a full-path
  `pgrep -f` guard on the TEE daemon starts, and a cleanup trap that unmounts
  on failure.
- **Patch B** — `PATCH_B_chcon_snippet.sh`: sets
  `chcon u:object_r:vendor_file:s0` on the injected TrustKernel binaries and
  libraries so SELinux doesn't block them.
- **Patch C** — the 16 TrustKernel TEE blobs themselves. We SHA-256 matched all
  of them against the stock SW_V13 files in `/vendor/bin/`, `/vendor/bin/hw/`
  and `/vendor/lib64/` — zero mismatches.

The startup order matters: `teed` → KeyMint 3.0 (`trustkernel`) → Gatekeeper
(`trustkernel`). The T6 data sits on tmpfs under `/tmp/vendor/t6/...` and never
touches encrypted `/data`. The boot command line uses
`androidboot.selinux=permissive`.

## Where the build happens

On the phone (Termux) we keep the text sources, do ramdisk-level test images
with `magiskboot`, check runtime state via `adb shell` / root shell, and push
commits over SSH.

A real TWRP build needs an Arch Linux host: `repo sync` the TWRP 14.1 tree,
clone the lxx521 device tree and kernel, apply the patch to
`bootable/recovery/partitionmanager.cpp`, wire in `prepdecrypt.sh` and
`init.recovery.trustkernel.rc`, then
`lunch twrp_lxx521-ap2a-eng && mka recoveryimage vendorbootimage`. Check the
output with `sha256sum` before flashing.

`.gitignore` keeps `*.img`, `*.zip`, `*.tar*`, `*.bin` (and APKs, kernel
modules, lz4/cpio files) out of Git. Binaries belong on Releases. Local build
trees and scratch files are ignored too.

## Flashing and rolling back

```bash
adb sideload LXX521_SmoothROM_20261202_fixed_v21.zip              # full ROM
adb sideload LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip  # after an OTA
adb sideload LXX521_SmoothROM_20261202_v21_all_in_one.zip         # auto-detect
```

For the modules: KernelSU app → Modules → Install from storage → pick the ZIP
→ reboot. Both `LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip` and
`ios-glass-overlay-1.0.zip` install that way.

If something goes wrong:

```bash
adb sideload LXX521_Stock_Rollback_20261202.zip
# or fastboot flash the seven stock images:
# boot, init_boot, vendor_boot, dtbo, vbmeta, vbmeta_system, vbmeta_vendor
```

Stock images are backed up in `/sdcard/lxx521_backup/` with their own
`SHA256SUMS.txt`.

## After flashing

```bash
adb shell getprop sys.boot_completed                       # 1
adb shell "cat /proc/swaps | grep zram0"                   # zram0 active
adb shell "pm list packages -e | grep -E 'mediatek.telephony|mediatek.ims|mms.service'"
adb shell "cat /cache/display_freq_cap.log | tail"         # 1.5 doze / 2.5 awake
adb shell "cmd overlay list | grep ios_glass"              # four [x] lines
adb shell "dmesg | grep -i erofs.*error"                   # empty
```

Every one of those passed in the last audit, along with the six ZIP hashes
and the 16 blob comparisons against SW_V13.

### After flashing the updated module — quick end-to-end check

KernelSU runs the module's **root** `service.sh`. That's the authoritative one,
with the full-path `run_script_once()` guard. The `system/bin/service.sh` copy
is a legacy leftover and isn't used at boot; it's harmless, but keeping it in
sync avoids confusion.

Once you've flashed and rebooted, check that the daemons really auto-started
once each:

```bash
su
cat /data/local/tmp/smoothrom_privacy_guard.pid     # live PID
cat /data/local/tmp/smoothrom_display_freq_cap.pid  # live PID
ps -A | grep -E 'privacy_guard|display_freq_cap' | grep -v grep
cmd overlay list | grep ios_glass                   # four [x] lines
: > /cache/ios_glass_overlay.log                    # optional: clear old log noise
```

Expected: exactly one of each script, both PIDs pointing at live processes,
and a 1.5 GHz doze / 2.5 GHz awake pattern in `/cache/display_freq_cap.log`.
The overlay log should be quiet after a clean boot.

## Safety stuff, honestly

- Unlocking the bootloader **erases user data**. Back up first.
- Keep a verified copy of stock `vendor_boot.img` — its hash is in
  `/storage/emulated/0/lxx521_backup/SHA256SUMS.txt`.
- **Never** flash `preloader`, `nvram`, `nvdata`, `modem` or `persist`.
- Verify with `sha256sum -c SHA256SUMS.txt` before any flash.
- Battery above 70%, and check the active slot (`_a` on this device).
- Don't flash `ksu_lxx521_init_boot.img` to `vendor_boot`.
- This is unofficial. Proceed at your own risk.

## Repo layout

```
README.md               this file
RELEASE_NOTES.md        plain notes on what's in the release
PC_COMMANDS.txt         copy-paste commands for Termux / Windows
SHA256SUMS.txt          hashes for the six release ZIPs
REPO_METADATA.txt       description and topics for GitHub About
.gitignore              keeps binaries and local build trees out
VERSION                 single source of truth for version number
build.sh                build script (reads VERSION, creates module ZIP)
scripts/                the KernelSU module scripts (incl. module.prop)
ios-glass-overlay/      module.prop, service.sh, uninstall.sh
recovery-patches/       prepdecrypt.sh, PATCH_B_chcon_snippet.sh
.github/workflows/      CI/CD pipeline (build, test, release)
```

## Building the module

```bash
# From repo root
./build.sh
# Output: LXX521_SmoothROM_YYYYMMDD_vXX_full_features_ksu_module.zip + .sha256
```

The `VERSION` file is the single source of truth. Update it, run `./build.sh`, and the ZIP name, `module.prop`, and internal `VERSION` file all stay in sync.
