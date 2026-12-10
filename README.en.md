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
  https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.1-miui
- Root-detection test result: **100% undetected**.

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
