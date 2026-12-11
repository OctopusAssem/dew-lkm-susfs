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
