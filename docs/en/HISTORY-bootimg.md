# History: the boot.img kernel-replacement path — and why it was abandoned

> Executive summary: replacing the stock kernel (boot.img) with a custom BakaSU+SUSFS build
> FAILED on this device. Two days of experiments produced a proven root cause (missing AVB0
> boot signature) and a signature-fixed image — but it was never flashed, and the whole path
> was shelved on 2026-12-10 in favor of LKM-on-init_boot (see docs/en/NEW-STRATEGY.md).

## 1) What we were doing

Old goal: build a custom GKI kernel (AOSP android15-6.6 source) with BakaSU (KernelSU fork)
+ SUSFS, and swap it into boot.img — the same approach as the rosemary project.

## 2) Experiment matrix (CI in the dew-custom-recovery-kernel repo)

| Experiment | Source | Toolchain | Result |
|---|---|---|---|
| T1 | AOSP + llvm-r536225 | — | bootloop |
| T2 / M1 | MiCode (Xiaomi source) + r536225 + CRC pinning | pin | bootloop |
| T3 | AOSP + llvm-r510928 (same as stock) + exact config | clean | build OK (never flashed) |
| sigfix | T3 + stock AVB0 signature copied | pin | build OK (never flashed — shelved) |

## 3) The root cause we found

- Every crash happened BEFORE the kernel booted: `ro.boot.bootreason = lk_crash` — the
  **bootloader (LK) itself** was crashing.
- The stock image carries an **AVB0 boot signature** after the kernel (avbtool 1.3.0, at
  page 3555 of the stock image; two blocks: 256 header + 576 auth + 1408 aux).
- Our repacked images had **no AVB0 at all** → unlocked LK skips hash verification but
  crashes parsing the missing structure.
- A fix was later built (commit `437a3f7b` in dew-custom-recovery-kernel): copy the signature
  page from the md5-verified stock image and plant it right after the kernel
  (page `1 + ceil(kernel_len/4096)`). Fully verified on the artifact (AVB0 at page 3047,
  byte-identical to the signature page the user dumped himself).

## 4) Why it stopped anyway

- The sigfix image was **never flashed** — the path remained unproven.
- Meanwhile, init_boot injection (the official LKM path) worked on the first flash with zero
  boot risk.
- Decision (2026-12-10, user-directed): **stop digging in boot.img permanently** and move on.

## 5) Lessons recorded (for any future revisit)

1. On dew: **do not touch boot.img** — LK is extremely sensitive to the boot image layout.
2. If ever resumed: start from the ready `dew-boot-sigfix.img` (md5 `3ae73db1874e74f06157a16ca347fbaa`),
   instant rollback = flash the stock boot (`boot_a` md5 `7aa224784533aed919669e937816e8f5`).
3. The init_boot ramdisk is safe to modify and proven in practice — it is the base of the new path.
4. Page size = 4K — any future build must match the running kernel string
   `6.6.89-android15-8-g5a0ffb447c1d-ab13771415-4k` (the `-4k` suffix).
