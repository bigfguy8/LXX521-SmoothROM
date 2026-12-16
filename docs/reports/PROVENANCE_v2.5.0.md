# SmoothROM v2.5.0 — Artifact & Source Provenance

**Source branch:** `ios-ultimate-systemui-v250`
**Source baseline:** `35b9493cf2ab77401bf298e6f05741c635e354a8` (reconciliation changes are on top)
**Version:** `2.5.0` / versionCode `2500`
**Device audited:** LAVA LXX521 (MT6878), Android 15 / SDK 35 — read-only, no state changed

This file records the difference between the **v2.5.0 module that is installed on
the device** and the **corrected source tree** on the branch. It exists because
the installed ZIP was built from a pre-fix working tree; it is not byte-for-byte
reproducible from the current source.

---

## Installed artifact

| Item | Value |
|---|---|
| File | `LXX521_SmoothROM_v2.5.0_ALL_IN_ONE_KSU.zip` |
| SHA-256 | `fc99006f8c18c14d9297bc8c40c692879e0fcee4d94853ca11f55f6b2f305a7e` |
| Verified copies | `/sdcard/Download/LXX521_SmoothROM_v2.5.0_ALL_IN_ONE_KSU.zip` and `/data/adb/modules/LXX521_SmoothROM_v2.5.0_ALL_IN_ONE_KSU.zip` (identical hash) |
| Installed module directory | `/data/adb/modules/smoothrom250-allinone` |
| Installed `module.prop` id | `smoothrom240-allinone` (mismatch with directory name) |
| Installed version | `v2.5.0` / `2500` |
| Installed `srom_lib.sh` SHA-256 | `1a140806a49fcc0180f99b670a9e0229fc9a730e1374a51b648d0c49cf0a4c2e` (34,861 bytes) |
| Android dynamic-palette fix | **Absent** — the installed library only disables `com.android.systemui:neutral/accent/dynamic` |

### Pre-fix v2.5.0 artifact set

These are the hashes recorded by commit `f8cb012` for the pre-fix build. Only
the ALL-IN-ONE ZIP was installed on the device; the other eight are preserved
here because that older `SHA256SUMS.txt` was replaced when the corrected tree
was rebuilt.

| Artifact | SHA-256 |
|---|---|
| `LXX521_SmoothROM_v2.5.0_ALL_IN_ONE_KSU.zip` | `fc99006f8c18c14d9297bc8c40c692879e0fcee4d94853ca11f55f6b2f305a7e` |
| `LXX521_SmoothROM_v2.5.0_SystemUI_Ultimate_KSU.zip` | `bed3fa1daf838d5d0f754c999b70d80c9cef4a5b303bb0a337e7ec4ef8538bc3` |
| `LXX521_SmoothROM_v2.5.0_iOS_Battery_KSU.zip` | `fa366aaa2c5671bb8ce40b9618b6907cff2bc2362af2212829805323f65af695` |
| `LXX521_SmoothROM_v2.5.0_iOS_ControlCenter_KSU.zip` | `c12551947c444487e3fd090d65db130e328d0e3c2620b6aaaa273554753c8547` |
| `LXX521_SmoothROM_v2.5.0_iOS_Gestures_KSU.zip` | `11ec6d53e88a892853f5f93e498831a97f5d9cc5b9c29335227afbb3f667c90d` |
| `LXX521_SmoothROM_v2.5.0_iOS_LockScreen_KSU.zip` | `94ea1e9dcf414cd5eef79482bcd410de893de918180dec5078ef9ff66516428b` |
| `LXX521_SmoothROM_v2.5.0_iOS_Sounds_BootAnimation_KSU.zip` | `908d161bb0c733115bb51355d3fa3d8eafa6f1c67ac5733892841ef3dfe1111c` |
| `LXX521_SmoothROM_v2.5.0_iOS_StatusBar_KSU.zip` | `81e88ffdb0aeb38c62dce3ec8468c7e962b4fb751887df2d70da87987fd1e3e4` |
| `LXX521_SmoothROM_v2.5.0_iOS_Visual_Assets_KSU.zip` | `845fdb0495b6c6776eb0302fb90b064a6cee551e355e0f13dec22a3996b120b5` |

## Current branch source

| Item | Value |
|---|---|
| `lib/srom_lib.sh` SHA-256 | `ed07d0b6f3b0617d4f82227d45ada4daa52e623a90d6f72aa3937faa6182ceae` (35,094 bytes) |
| Android dynamic-palette fix | **Present** — disables `com.android.systemui:*` **and** `android:neutral`, `android:accent`, `android:dynamic` |
| ALL-IN-ONE id | `smoothrom250-allinone` (corrected in this change) |
| Rebuilt ALL-IN-ONE SHA-256 | `f73507984e302740eb13456575f8d6632e5ce809b3227ace48f0a1ec4c75df73` |
| Packaging | `Makefile` copies `lib/srom_lib.sh` into every module ZIP at `system/bin/srom_lib.sh` |

## Why the hashes differ

The `fc99006f…` build was produced before commit `f8cb012` added the
`android:*` dynamic-palette gating to `lib/srom_lib.sh`. Commit `f8cb012`
then recorded that earlier build's hashes in `SHA256SUMS.txt` and
`release_notes_v2.5.0.md` while also updating the source, so the recorded
ALL-IN-ONE hash no longer matched a fresh build of the committed tree.

The installed module also kept the old id `smoothrom240-allinone` even though
KernelSU installed it under `smoothrom250-allinone`. The source now uses
`smoothrom250-allinone`, matching the install directory. The corrected tree was
rebuilt and both `SHA256SUMS.txt` and the release-notes table were refreshed
from that build; the pre-fix values are preserved in the table above.

## Reproduction rule

`SHA256SUMS.txt` and the artifact table in `release_notes_v2.5.0.md` now
describe the **corrected-source artifacts**. Verify them with:

```sh
cd ~/LXX521-SmoothROM
make release SHELL=/data/data/com.termux/files/usr/bin/bash
sha256sum -c SHA256SUMS.txt
```

The rebuilt ALL-IN-ONE hash is `f7350798…`; it is intentionally different from
the installed `fc99006f…` build. Do not replace the installed hash in the
"Installed artifact" table: it identifies the module that is actually on the
device until a new ZIP is flashed.

## Release/tag status

No `v2.5.0` git tag or GitHub release exists yet; the latest published release
is `v2.2.3-full`. The `support=` and `release=` URLs in the ALL-IN-ONE
`module.prop` point at `/releases/tag/v2.5.0`, which will remain unreachable
until that tag is created.

## Scope / safety

This reconciliation changed only repository source and documentation. It did
not flash, reboot, install, enable/disable overlays, or write to the device,
backups, preloader, nvram, nvdata, modem, persist, or the `v2.2.2-full` /
`v2.2.3-full` tags.
