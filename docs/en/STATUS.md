# STATUS — last updated: 2026-12-10 (evening)

## ✅ FINAL RESULT: root + full SUSFS on the stock kernel — SUCCESS

- Root: `init_boot2.img` (official BakaSU manager → ksu.ko LKM) — working.
- **SUSFS: `susfs_guard_lkm` LKM (susfs4ksu-for-lkm v2.4.0-r7, android15-6.6) loaded and
  working** — 10 live /proc control nodes, `hide_from_apps=1`.
- Sane defaults out of the box: `/data/adb/` in the hide_mounts prefixes (1/64); the susfs
  nodes themselves + `/sys/module/susfs_guard_lkm` auto-hidden from apps (self-protection).
- Stock kernel in boot.img: **never touched** — zero bootloops through the whole project.
- Real-detection test: passed by the user (full success).

## Device state

| Item | Value |
|---|---|
| Firmware | `OS2.0.204.0.VBNTWXM` (Taiwan) — NO OTA, ever |
| Running kernel | `6.6.89-android15-8-g5a0ffb447c1d-ab13771415-4k` (stock) |
| Root | BakaSU LKM via init_boot (no Magisk anywhere) |
| SUSFS | susfs_guard_lkm LKM (module zip via manager) — 10 /proc nodes live |

## Spoofed manager (completed 2026-12-10) ✅

- **MiuiSystem** (package `com.miui.systemapp`) + a `ksu-miuisig-android15-6.6.ko` built with
  our signature via the Custom signature entry — release:
  https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.1-miui
- Install: install the APK, then from the OLD manager: Install / LKM / Direct install /
  Advanced Options / Use local LKM file / pick our .ko / reboot, then uninstall the old manager.

## Next steps

1. (Optional) flash the new .ko on the device to remove the old manager's isPrBuild banner.
2. Extra hiding rules as needed via the /proc/susfs_* nodes (this module speaks /proc).
3. Periodic real-detection tests (banks / Play Integrity) — last result: 100% undetected.
## 🔒 FINAL CLOSURE — project completed successfully (2026-12-10)

Every phase ✅: init_boot root · SUSFS LKM on the stock kernel · the spoofed **MiuiSystem** manager ·
our-signed `ksu.ko` (Custom entry) · public release · XDA announcement.
Root-detection result: **100% undetected**. Stock kernel never touched — **zero bootloops from day one to the last**.

### Credits & thanks
- The **BakaSU** team — manager + LKM module.
- **simonpunk** — susfs4ksu (the SUSFS root).
- **inforcqb** — susfs4ksu-for-lkm (SUSFS as an LKM — the key to stock-kernel success).
- The dew community: **PTX64** (device tree) · **kmoell** (OrangeFox) · **linastorvaldz** (recovery tree).
- **BrowserCode Agent** — analysis, CI builds, docs, release and XDA posting, from the first line to the last release.
