# 🎯 Ready-made files — full Redmi 15C (dew) root

Last updated: 2026-12-11 · Firmware: HyperOS `OS2.0.204.0.VBNTWXM` (Taiwan, Android 15)

## Summary

Root on this device = an **LKM module inside init_boot** (the stock kernel in boot.img is NEVER touched — zero bootloops):
the patched init_boot contains a `ksuinit` loader that brings up our-signed **BakaSU/KernelSU** module, then a **SUSFS** module hides the root. Result: **100% undetected** by every root-detection app, and the only manager accepted = our spoofed **MiuiSystem**.

## Files (all here and on the [release](https://github.com/OctopusAssem/MiuiSystem/releases/tag/v1.0.1-miui))

| File | What it is |
|---|---|
| `init_boot2-miuisig-device-verified.img` | The patched init_boot — **a real dump from a working device** (verified byte-by-byte) — **the main file** |
| `miuisystem-v1.0.1.apk` | The spoofed manager (named MiuiSystem — looks like any system app) |
| `ksu-miuisig-android15-6.6.ko` | Our-signed LKM module (already embedded in the ready image) |

## Usage (fresh / formatted device — 3 steps)

```
fastboot flash init_boot init_boot2-miuisig-device-verified.img
fastboot reboot
```
Then install `miuisystem-v1.0.1.apk` → root shows **Working immediately**.
Optional: SUSFS module (`susfs_guard_lkm`) from Modules → reboot.

- No OrangeFox, no official manager, no patching — the long 9-step method is in the [main README](../README.en.md).
- **NO OTA ever** · Taiwan-204 stock only · safe rollback = flash the stock init_boot.
- Guide page: https://octopusassem.github.io/dew-en.html

---
[العربية](README.md)

## 📊 Added capabilities — LIVE results from the device (2026-12-11)

| # | Capability | Live proof |
|---|-----------|------------|
| 1 | Full LKM root | `uid=0(root)` with context `u:r:ksu:s0` |
| 2 | Stock kernel intact | `6.6.89-android15-8-g5a0ffb447c1d-ab13771415-4k` — never flashed |
| 3 | Live su interception | dmesg: `KernelSU: sys_execve su found → su->ksud!` |
| 4 | 5 installed syscall hooks | openat/openat2 + compat — 282,844 calls observed |
| 5 | Full stat layer | 511,000+ stat ops logged, rewrites=0 |
| 6 | /data/adb hidden | mount prefix `/data/adb/` (1/64) |
| 7 | Module self-hidden | `susfs_guard_lkm` hidden from /sys/module (1/16) |
| 8 | /proc nodes self-protected | all 11 nodes `[ours: clear/del refuse it]` |
| 9 | hide_from_apps=1 | protected paths invisible to apps |
| 10 | Dedicated symbol map | `SUSFSMAP.6.6.89-android15-8-...-4k` — built for this exact kernel |
| 11 | Armed AVC spoof | su_sid=83 / priv_app_sid=1387 |
| 12 | Ready UID filter | `susfs_priority_uid` — shields allowed apps |

**Bottom line: zero bootloops from day one + 100% undetected — all of it as a module on the STOCK kernel.**

## 🧾 Full live report (2026-12-11 — from a real device)

Complete ADB audit on a device running the method (read-only checks):

- **Device:** 25078RA3EA (dew) · Android 15 · stock kernel `6.6.89-android15-8-g5a0ffb447c1d-ab13771415-4k`
- **Root:** `uid=0(root)` with context `u:r:ksu:s0` — ALL capabilities (`CapEff: 000001ffffffffff`)
- **Stealth beyond excellent:** `SELinux: Enforcing` · `VerifiedBoot: green` · `FlashLocked: 1` (done by `playintegrityfix` + `tricky_store` — the device is actually unlocked but reads locked = **Play Integrity passing**)
- **Full stack (7 modules):** susfs_guard_lkm · playintegrityfix · tricky_store · zygisk_lsposed · zygisksu · play-detach · TA_utl
- **Hooks under load:** 5 hooks installed — **5.3M calls observed**, 9M+ stat ops — `err=0`, `deny=0` (zero errors)
- **Self-hiding:** module hidden from /sys/module + all 11 /proc nodes protected `[ours: clear/del refuse it]` + even the WebUI app paths hidden
- **Live dmesg:** `KernelSU: sys_execve su found → su->ksud!` — interception happening in real time
- **Symbol map:** `susfs_probe_map` (128B) built for kernel `6.6.89-android15-8-...-4k` exactly
