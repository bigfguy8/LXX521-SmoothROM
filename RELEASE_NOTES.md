# SmoothROM v2.1 — Release Notes

**Device:** Lava Play Ultra 5G (lxx521 / MT6878) · Android 15 (API 35) · KernelSU  
**Base:** Stock SW_V13 (`LAVA_LXX521_SW_V13_HW_V1.0_20260811`)  
**Source repo:** https://github.com/bigfguy8/LXX521-SmoothROM-v2.1  
**TWRP tree:** https://github.com/bigfguy8/TWRP-Lava-Play-Ultra-lxx521

See `README.md` for full technical documentation, build boundaries and safety
precautions.

---

## Packages (6 ZIPs)

| Package | SHA-256 | Purpose |
|---------|---------|---------|
| `LXX521_SmoothROM_20261202_fixed_v21.zip` | `3d1f259d837d217d56adff73412b1a7a980add29e232c630c56e6b614b3d0127` | Full ROM — 7 stock partitions + system mods |
| `LXX521_SmoothROM_20261202_v21_all_in_one.zip` | `4b6fec71843a22a3708dc6b832e5bba481de16b482eb93f7eded5e5ab5c61532` | Auto-detects KSU/Magisk/recovery ($3) |
| `LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip` | `1e95cd5b3744a4b81b7f64ee1678ac1b112005e73648883e6b6ac0d761fd112e` | OTA-independent, no partition images |
| `LXX521_SmoothROM_20261202_v21_root_module.zip` | `022afd11e056c1ddc689ec1a8f6706f3eb1af9360e38f01492ef7cf06b2a0fdd` | Basic Magisk/KernelSU module |
| `LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip` | `252199ede0583928278edc71b218979ec297d75bd94abebf54572acd4c70f7fa` | Full-feature KernelSU module |
| `LXX521_Stock_Rollback_20261202.zip` | `584c107eca9b5502b4938e4041916e950bc7564c0081cfcad463302f868fbf53` | Emergency rollback — 7 stock partitions |

`sha256sum -c SHA256SUMS.txt` → 6/6 OK.

---

## Highlights

### iOS Glass Overlay (systemless)
- `ios-glass-overlay/` module creates translucent framework tinting via
  `cmd overlay fabricate` (`ios_glass_surface`, `ios_glass_surface2`,
  `ios_glass_accent`, `ios_glass_bg`) — **no /system writes**.
- Single-instance PID lockfile + full-path cmdline guard; `uninstall.sh`
  cleans up `.frro`/idmap files. Log: `/cache/ios_glass_overlay.log`.
- Release ZIP: `ios-glass-overlay-1.0.zip` (excluded from Git by `.gitignore`).

### KernelSU module
- `display_freq_cap.sh`: `policy4` capped to **1.5 GHz** on display OFF/DOZE,
  restored to stock **2.5 GHz** on AWAKE (log: `/cache/display_freq_cap.log`).
- `run_script_once()`: full-path guard (PID lockfile + `pgrep -f` full path +
  `ps` fallback) prevents duplicate `privacy_guard.sh` /
  `display_freq_cap.sh` instances.
- 20 scripts total: battery, RAM, perf, debloat (telephony-safe), network,
  privacy, UI, diagnostics. All run from the module bin path.

### Recovery decryption patches (`recovery-patches/`)
- **Patch A** — `prepdecrypt.sh`: `set -eu`, PID lockfile, `pgrep -f` full-path
  guard on TEE daemon starts, cleanup trap.
- **Patch B** — `PATCH_B_chcon_snippet.sh`: `chcon u:object_r:vendor_file:s0`
  on injected TrustKernel binaries/libraries.
- **Patch C** — 16 TrustKernel TEE blobs SHA-256 verified against stock SW_V13
  device blobs — **0 mismatches**.
- Test recovery image: `LXX521_test_recovery_20261203.img` — SHA-256
  `ecc14a2181c93457757bec72214afae33a7fdab411bb00f416903d5e7f99026c`
  (verification artifact, not flashed).

---

## Flashing

```bash
adb sideload LXX521_SmoothROM_20261202_fixed_v21.zip          # full ROM
adb sideload LXX521_SmoothROM_20261202_v21_universal_ota_safe.zip  # OTA-safe
adb sideload LXX521_SmoothROM_20261202_v21_all_in_one.zip     # auto-detect
adb sideload LXX521_Stock_Rollback_20261202.zip               # rollback
```
KernelSU module: KernelSU app → Modules → Install from storage →
`LXX521_SmoothROM_FULL_FEATURES_KSU_module.zip` → reboot.

---

## Verification History (all PASS)

| Check | Status |
|-------|--------|
| `sys.boot_completed = 1` | PASS |
| ZRAM active | PASS |
| Telephony packages enabled | PASS |
| Module scripts active / zero EROFS errors | PASS |
| Inert overlay removed | PASS |
| Single `privacy_guard.sh` instance | PASS |
| 1.5 GHz doze / 2.5 GHz awake cap+restore | PASS |
| 6 ZIP integrity + SHA-256 | PASS |
| 16 TEE blobs vs stock SW_V13 | PASS (0 mismatches) |

---

## Build Boundary

Phone (Termux): text sources, ramdisk-level test images (`magiskboot`),
runtime verification, git over SSH.  
Arch Linux host: full TWRP `repo sync` + `mka recoveryimage`, apply patches,
verify and repack release ZIPs. Binary artifacts are excluded by `.gitignore`
and delivered as GitHub Releases.

**Safety:** unlock erases data; never flash `preloader`/`nvram`/`nvdata`/
`modem`/`persist`; keep stock `vendor_boot.img` backup; verify checksums first.
