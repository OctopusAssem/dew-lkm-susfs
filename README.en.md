# dew-lkm-susfs — Rooting Redmi 15C (dew) WITHOUT touching the kernel

Device: Redmi 15C (dew) · HyperOS `OS2.0.204.0.VBNTWXM` (Taiwan) · GKI 2.0 · KMI `android15-6.6` · 4K pages

English docs: [README.en.md](README.en.md) | العربية: [README.md](../README.md)

> **✅ RESULT (2026-12-10): root + full SUSFS running on the STOCK kernel. Zero bootloops, boot.img never touched.**

## The idea (final strategy)

In GKI 2.0 on this device:
- `boot.img` = **raw kernel only** (empty ramdisk) — stays STOCK forever, never flashed.
- `init_boot` = **generic ramdisk** (no kernel) — safe to modify.

- **Root** = BakaSU (KernelSU fork) official manager patches `init_boot`, injecting the
  **`ksu.ko` LKM** (loadable kernel module). Flash `init_boot2.img` once via fastboot.
- **SUSFS** = [`susfs4ksu-for-lkm`](https://github.com/inforcqb/susfs4ksu-for-lkm)
  (`susfs_guard_lkm`) — a full port of simonpunk's susfs4ksu **as a loadable kernel module**,
  running on the stock GKI kernel via inline hooks (`patch_memory`) + KallRecon symbol
  resolution. Installed as a normal KernelSU manager module zip — no kernel compilation at all.
- Optionally later: a custom (spoofed) manager app.

## Why not replace the kernel (boot.img)? — the failed old path

The original approach (build a custom BakaSU+SUSFS kernel, replace boot.img) **failed** on
this device after two days of experiments: the bootloader (LK) crashes (`lk_crash`) on
repacked boot images — our repacks lacked the stock **AVB0 boot signature**; a signature-fixed
image was built and fully verified but never flashed, and the whole path was shelved in favor
of init_boot injection, which **worked on the first try with zero risk**. Full story:
[docs/en/HISTORY-bootimg.md](docs/en/HISTORY-bootimg.md)

## The complete recipe (all steps, tested)

### 1. Unlock the bootloader (official Xiaomi method)
Required first. Wipes the device — back up before. On this device unlock day = full dd dumps first.

### 2. Root via init_boot (BakaSU manager)
1. Install the BakaSU manager app.
2. In the manager, choose Install → **patch `init_boot.img`** (the stock one from the Taiwan firmware).
3. It produces `init_boot2.img` → flash:
   ```
   fastboot flash init_boot init_boot2.img
   ```
4. Reboot — root works, manager works, `boot.img` untouched.
   *(No Magisk anywhere. Worst case if this fails: flash the stock init_boot back — no bootloop risk.)*

### 3. SUSFS on the stock kernel (susfs_guard_lkm)
1. Download **`susfs_guard_lkm-module-v2.4.0-r7-arm64.zip`** from the
   [releases](https://github.com/inforcqb/susfs4ksu-for-lkm/releases) (it contains the
   `android15-6.6` `.ko` among all KMIs).
2. BakaSU manager → **Modules → Install from storage** → pick the zip → reboot.
3. The module auto-detects the running KMI from `/proc/sys/kernel/osrelease` and `insmod`s
   the matching `.ko` at the `post-fs-data` stage (skips itself if susfs already exists).

### 4. Verify
```
su -c "ls /proc/ | grep susfs"        # → 10 control nodes: susfs_path, susfs_kstat, ...
su -c "cat /proc/susfs_path"          # → hide_from_apps=1 + self-protected node list
su -c "cat /proc/susfs_hide_mounts"   # → prefixes: /data/adb/  (pre-configured!)
```
Out of the box: `/data/adb/` mounts hidden; the susfs nodes themselves and
`/sys/module/susfs_guard_lkm` are hidden from apps (self-protection).

## Spoofed manager + paired .ko (DONE)

- **MiuiSystem** — spoofed BakaSU manager (package `com.miui.systemapp`) + `ksu-miuisig-android15-6.6.ko`
  built with our signature via the Custom signature entry. Download:
  https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.2-miui (v1.0.2 = anti-fingerprint hardened)
- Root-detection test result: **100% undetected**.

## 🕶️ Stealth architecture (2026-12-20) — passing strict detectors on Android 15

Field results with [`susfs_guard_lkm`](https://github.com/inforcqb/susfs4ksu-for-lkm) v2.4.0 + Zygisk Next +
LSPosed + TrickyStore + the hardened MiuiSystem manager, tested against forensic detectors (Duck Detector,
Momo) on Android 15:

**Play Integrity: STRONG · Bootloader check: CLEAR (locked + attested) · Root managers: 0 matches · Memory/maps: clean.**

### ⛔ The `sus_path` kernel-panic trap (read before touching rules)

`ksu_susfs config sus_path add /data/app/...` or any `/data/data/...` path = **instant kernel panic / reboot**
the moment a scanner (Momo) enumerates installed apps: `system_server`'s PackageManager cache cross-checks its
entries with raw VFS syscalls (`stat`/`openat`), hits the hidden inode and the susfs LSM path-layer denies the
lookup inside the kernel. **Never register installed-app directories in `sus_path`.** Module *libraries* are
hidden with `sus_map` instead (inode-based, no VFS deny) — that is safe.

### ✅ The winning multi-layer stack (no reboots, full stability)

1. **Kernel memory stealth — `sus_map`:** register every Zygisk-injected module library
   (`/data/adb/modules/...` — Zygisk Next, LSPosed, PIF, COPG) so the real file disappears from
   `/proc/<pid>/maps`, `smaps`, `smaps_rollup`, `map_files` and `pagemap`. Excluded: `libtricky_store.so`
   (runs inside `keystore2`, uid < 10000 — not injected into app processes).
2. **File redirection + map hiding must be PAIRED — `open_redirect` + `sus_map`:** `open_redirect`
   (uid_scheme 3 = unmounted app) spoofs what `openat()` reads, but a detector that `mmap`s the library still
   sees the ORIGINAL path in `/proc/self/maps` (a "maps-only module" anomaly — not reported by
   `dl_iterate_phdr`, but flagged by strict scanners). Pairing both on the same `.so` removes the anomaly
   completely — and, unlike `sus_path`, without any panic risk.
3. **Source-level manager hardening (the permanent fix):** the MiuiSystem manager repo was rebuilt with
   neutral native-lib names (`libmiui_sys_core/bridge/helper.so`), neutralized zygote manifest traits and
   moved `Application`/launcher classes out of the old namespace — while keeping `applicationId
   com.miui.systemapp` and the EXACT signing certificate the kernel expects (V2/V3 scheme, DER 723 bytes,
   SHA-256 `2cb5d8d9e1783d28e9d49f0ca9b67c6edf371d9b25596678e61a4e03a4b4cb1f`). Kernel root authorization
   survives without touching the kernel: install-over-the-old-app, no re-flash, no reboot.
   Release: [MiuiSystem v1.0.2-miui](https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.2-miui)
4. **Valid keybox + ADB hygiene:** a fresh RKP `keybox.xml` (the old one had an expired leaf/intermediate
   certificate → `CertificateExpiredException` in TEE attestation) turned the Bootloader check CLEAR
   ("locked and attested verified"), and disabling USB debugging in daily use clears the ADB-runtime and
   system-properties warnings.

### One command: hide all module libraries

**`scripts/sync_susfs_maps.sh`** scans `/data/adb/modules` for every active module `.so` and registers it via
`ksu_susfs config sus_map add` (persistent in `/data/adb/ksu/.susfs.json`, idempotent, `--dry-run`/`--list`):

```sh
su -c "sh /path/to/sync_susfs_maps.sh"
```

> Note on rule storage: unlike traditional susfs4ksu builds that read flat text files (`sus_maps.txt`), this
> LKM keeps persistent rules in `/data/adb/ksu/.susfs.json` managed via `ksu_susfs config ...`.

## Safety model

- **boot.img is never touched → the bootloader can never crash → no bootloops, ever.**
- Every component rolls back with one step:
  - root: `fastboot flash init_boot <stock init_boot>` (or keep `init_boot2.img`).
  - SUSFS: disable/delete the module in the manager (or `rmmod susfs_guard_lkm` live).
- NEVER use Global-217 firmware files on this Taiwan-204 device. NO OTA.
- Real-detection test: banking apps / Play Integrity — rules can be tuned via `/proc/susfs_*` nodes.

## Repo layout

| File | Content |
|---|---|
| [docs/HISTORY-bootimg.md](docs/HISTORY-bootimg.md) | the failed boot.img path + lessons (AR) / [en](docs/en/HISTORY-bootimg.md) |
| [docs/NEW-STRATEGY.md](docs/NEW-STRATEGY.md) | why susfs-as-LKM, survey results (AR) / [en](docs/en/NEW-STRATEGY.md) |
| [docs/STATUS.md](docs/STATUS.md) | live device state (AR) / [en](docs/en/STATUS.md) |
| [scripts/sync_susfs_maps.sh](scripts/sync_susfs_maps.sh) | one-command sus_map registration for all module libraries (memory stealth) |

## ⚡ Fast path — ready files in the [`final/`](final/) folder

`final/` in this repo holds the summary (AR+EN) and all ready files: the byte-verified patched image + the manager + the module. 3 steps for a fresh device: flash `init_boot2-miuisig-device-verified.img` → reboot → install the MiuiSystem APK.

## 📋 Final execution steps — the correct, tested order

### Required files (exact names)

| File | Source |
|---|---|
| `OrangeFox-R12.0_A15-Unofficial-dew.img` | [kmoell/dew-fox releases](https://github.com/kmoell/dew-fox/releases) |
| `ReSukiSU_v4.2.0-rc3_35171-arm64-v8a-release.apk` (official manager) | [Baka-SU/BakaSU v4.2.0-rc3](https://github.com/Baka-SU/BakaSU/releases/tag/v4.2.0-rc3) |
| `init_boot.img` (stock — Taiwan 204) | from `dew_tw_global_images_OS2.0.204.0.VBNTWXM_15.0.zip` — `images/` folder — [mifirm](https://mifirm.net/model/dew.ttt#global) |
| `ksu-miuisig-android15-6.6.ko` (our signature) | [MiuiSystem v1.0.1-miui](https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.1-miui) |
| `MiuiSystem_v1.0.1-miui_35216-arm64-v8a-release.apk` (spoofed manager) | [MiuiSystem v1.0.1-miui](https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.1-miui) |
| `susfs_guard_lkm-module-v2.4.0-r7-arm64.zip` (optional — SUSFS) | [inforcqb/susfs4ksu-for-lkm releases](https://github.com/inforcqb/susfs4ksu-for-lkm/releases) |

### Steps

1. **Unlock the bootloader officially** (Mi Unlock) — mandatory first.

2. **Custom recovery FIRST** — flash OrangeFox to `vendor_boot` (dew has NO dedicated
   recovery partition):
   ```
   fastboot flash vendor_boot OrangeFox-R12.0_A15-Unofficial-dew.img
   ```
   Then **reboot to recovery**.

3. **The official manager** — install `ReSukiSU_v4.2.0-rc3_35171-arm64-v8a-release.apk`.
   On first open it will **NOT see root** — normal, no root exists yet.

4. **Create the patch** — in the official manager: Install → pick the STOCK `init_boot.img`
   (Taiwan 204) → the manager outputs the patched `init_boot2.img`.

5. **Flash the patch** — `init_boot2.img` is what gets flashed onto `init_boot`,
   **from inside the OrangeFox recovery** (Install → select `init_boot2.img` → init_boot
   partition). Alternative: `fastboot flash init_boot init_boot2.img` — then **reboot**.

6. **Inject OUR-signed LKM (the critical step)** — once the device boots (the official
   manager now sees root): in the official manager → **Install → LKM → Direct install →
   Advanced Options → Use local LKM file** → pick `ksu-miuisig-android15-6.6.ko` →
   **Recommended** → **Next** → the device does a **restart**.
   ⚠️ This step is what makes the **spoofed manager (MiuiSystem)** see and own the root —
   the new `ksu.ko` is built with OUR signature, the only one accepted afterwards.

7. **The spoofed manager** — install `MiuiSystem_v1.0.1-miui_35216-arm64-v8a-release.apk`
   → it sees the root as Working.

8. **Cleanup** — uninstall the official manager; the spoofed one (MiuiSystem) is all you need.

9. **(Optional) SUSFS** — in MiuiSystem: Modules → Install →
   `susfs_guard_lkm-module-v2.4.0-r7-arm64.zip` → reboot.

### Standing rules
- NO OTA, ever — stay on Android 15.
- NEVER flash Global-217 package files on this device — Taiwan-204 stock only.
- Charge ≥ 30%; never pull the cable mid-flash (wait 30s).
- Safe rollback: `fastboot flash init_boot init_boot.img` (stock) — kernel never touched.

## ⚡ FAST PATH (ready-made, from the release) — one file only

The final patched init_boot is ready on the [v1.0.1-miui release](https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.1-miui):
**`init_boot2-miuisig-device-verified.img`** — a real dump taken from a device running the full method (verified byte-by-byte: contains ksuinit + the official `ksu-miuisig-android15-6.6.ko` module + intact stock init).

### Fresh / formatted device — just 3 steps:
```
fastboot flash init_boot init_boot2-miuisig-device-verified.img
fastboot reboot
```
Then install `MiuiSystem_v1.0.1-miui_35216-arm64-v8a-release.apk` → root shows Working immediately.
(Optional: SUSFS module from Modules → reboot.) **No OrangeFox, no official manager, no patching needed.**

> The long 9-step method below = build it yourself from scratch if you don't have the file. This fast path = the exact same final result.
