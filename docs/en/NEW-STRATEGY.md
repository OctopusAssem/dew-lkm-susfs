# The final strategy: SUSFS as an LKM on the stock kernel

## Proven technical facts (survey of 2026-12-10)

1. **The SUSFS core is kernel-side code** (`fs/susfs.c` + edits to fs/stat.c, fs/namei.c, ...
   from simonpunk/susfs4ksu).
   - BakaSU (`Baka-SU/BakaSU`, moved from ReSukiSU/ReSukiSU) has `CONFIG_KSU_SUSFS` in its
     Kconfig, but its Kbuild deliberately fails when the target kernel lacks `fs/susfs.c`:
     `$(error You should integrate susfs in your kernel.)`
2. **The official LKM builds (both BakaSU and SukiSU-Nova) contain NO susfs**:
   - BakaSU `ddk-lkm.yml`: `CONFIG_KSU=m CONFIG_KSU_MULTI_MANAGER_SUPPORT=y CONFIG_KSU_TRACEPOINT_HOOK=y`
   - SukiSU-Nova `ddk-lkm.yml`: `CONFIG_KSU=m CONFIG_KPM=y`
   - This is exactly why the root module currently on the device (init_boot2.img) has no susfs.
3. **The official manager accepts a custom .ko file** (`LkmSelection.LkmUri` — Install → LKM →
   Select file) — useful if we ever build our own ksu.ko.

## The working solution: susfs4ksu-for-lkm (susfs_guard_lkm)

Repo **`inforcqb/susfs4ksu-for-lkm`** = a complete port of susfs4ksu **as a loadable kernel
module** that runs **on a stock GKI kernel without recompiling it**, using:
- inline hooks via `patch_memory` (from SukiSU-Ultra), and
- symbol resolution via **KallRecon** (kallsyms without exported symbols).

Ready-made per-KMI releases — **`susfs_guard_lkm-android15-6.6.ko`** (v2.4.0-r7) — plus a
**KernelSU manager module zip** (`susfs_guard_lkm-module-<tag>-arm64.zip`): flash it in the
manager, it reads `/proc/sys/kernel/osrelease`, loads the matching `.ko` at `post-fs-data`
(or `early_load`), skips if susfs already exists, and uninstalls by removing the module.
Control interface = `/proc/susfs_*` nodes (sus_path / sus_mount / sus_kstat / ... rules).

## On-device test plan (zero risk)

| # | Step | If it fails |
|---|------|-------------|
| 1 | Download `susfs_guard_lkm-module-v2.4.0-r7-arm64.zip` from the release | — |
| 2 | BakaSU manager → Modules → Install from storage → pick the zip | — |
| 3 | Reboot | — |
| 4 | Check: `su -c "dmesg | grep -i susfs"`, `ls /proc/ | grep susfs`, manager SUSFS screen | If insmod fails (ABI/page mismatch) the device simply boots without hiding; delete the module and move on |
| 5 | If loaded: configure hiding rules (sus_path for /data/adb, mounts, uname spoof, ...) | — |
| 6 | If the manager's SUSFS screen stays blank: control everything via `/proc/susfs_*` | — |

## Our own builds (fallback — later if ever needed)

- Custom ksu.ko = the official `ddk-lkm.yml` recipe inside container
  `ghcr.io/ylarod/ddk-min:android15-6.6-20260828`. Lesson learned (failed run 48520545004):
  Kconfig choice flags passed on the make command line do NOT reach the C preprocessor —
  `#error Unsupported hook type` in preinit/init. Fix: write the .config properly
  (scripts/config + olddefconfig in the ddk tree) or use `KCFLAGS="-DCONFIG_KSU_SUSFS ..."`.
- Custom susfs LKM = build from the susfs4ksu-for-lkm source itself (open, GPL-2.0).

> Decision: **start from the ready-made module** — the fastest route to root + full SUSFS on
> the stock kernel.
