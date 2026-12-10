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

## Next steps

1. Extra hiding rules per app via /proc/susfs_* nodes (the official manager speaks the old
   ioctl ABI; this module speaks /proc — if the manager screen is blank, use the nodes).
2. (Optional, later) custom spoofed manager; custom ksu.ko/susfs builds if ever needed.
