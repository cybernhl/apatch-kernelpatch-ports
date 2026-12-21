# HUAWEI P50 Pro (JAD-AL80) — 5.4.86-qgki-g25655b54fb05-dirty

Device evidence (Sit, 2026-12-18):

- Device: HUAWEI P50 Pro (`JAD-AL80`), Snapdragon 888 (SM8350, lahaina)
- Build: HarmonyOS 4.2.0.211 (C00E182R5P7), Android 12 / API 31
- Kernel: `5.4.86-qgki-g25655b54fb05-dirty`, built 2026-09-21 19:27:15 CST
  with clang r383902b

## Source and config (substitute, unproven)

No official HUAWEI kernel source for this device/build was found: the
Huawei Open Source Release Center lists no P50 Pro / JAD-AL80 kernel
package we could locate, and commit `25655b54fb05` is not in any public
tree we could locate. There is also **no device config dump yet** —
that is the biggest gap for this target.

Substitute used by [`../apatch/build.sh`](../apatch/build.sh):

- Tree: OnePlusOSS/android_kernel_oneplus_sm8350
  `d0af825cb8846321b92dcab4af223159da93ca41` (branch
  `oneplus/SM8350_S_12.0_9Pro`, "Synchronize codes for OnePlus 9 Oxygen
  LE2111_11_C.44"; closest published same-SUBLEVEL 5.4.86 lahaina tree,
  Android 12, same SoC).
- Config: the QGKI merge the release string implies —
  `gki_defconfig` + `vendor/lahaina_GKI.config` +
  `vendor/lahaina_QGKI.config` (the QGKI fragment itself sets
  `CONFIG_LOCALVERSION="-qgki"` and unsets `TRIM_UNUSED_KSYMS`),
  `LOCALVERSION` overridden to `-qgki-g25655b54fb05-dirty` so
  kernelrelease matches the device character-for-character, including
  the trailing `-dirty` (`LOCALVERSION_AUTO` disabled and
  `LOCALVERSION=` exported so `setlocalversion` appends nothing).
  Effective config saved in
  [`devices/huawei-p50-pro/`](../../../../devices/huawei-p50-pro/README.md).
  Key values: `CFI_CLANG=y`, `LTO_CLANG=y`, `SHADOW_CALL_STACK=y`,
  `MODVERSIONS=y`, `KPROBES=y`, `PREEMPT=y`, `MODULE_UNLOAD=y`,
  `SMP=y`, `ARM64_PTR_AUTH=y`, `ARCH_LAHAINA=y`, `QGKI=y`.
- Substitute-tree build fixups in `build.sh` (documented inline, none
  of them core/QGKI ABI): empty-Kconfig stubs for two broken symlinks
  to `vendor/oplus/...` outside the OSS drop
  (`drivers/input/oplus_secure_drivers`, `drivers/soc/oplus/midas`,
  dropping `OPLUS_SECURE`/`OPLUS_FEATURE_MIDAS`), and disabling
  `UAPI_HEADER_TEST` (vendor camera uapi header fails hdrtest),
  `OPLUS_SM8350_CHARGER` (needs OPLUS feature macros from the Android
  vendor build env) and `OPLUS_FEATURE_SLABTRACE_DEBUG` (includes a
  `kernel/msm-5.4/...` path that assumes the full Android tree). The
  OPLUS items are vendor-specific features the HUAWEI kernel would not
  carry either.
- Toolchain: clang r383902b1 (device reports r383902b).
- Patches: this repo's existing 5.4 patch set 0001–0003, copied to
  [`../apatch/patches/`](../apatch/patches/README.md) and re-verified
  against the 5.4.86 lahaina tree (headers/exports audit in the
  patches README); they apply and build cleanly, no device-specific
  patch was needed. Only comment wording in 0001 was adjusted to name
  the lahaina tree instead of the tree it was first derived on.

## Built module

Reference local build (`bin/` is kept empty in the repo; download the CI-built `.ko` from the GitHub Actions artifact):

- `bin/huawei-p50-pro-5.4.86-qgki-kernelpatch.ko`, 2,154,872 bytes,
  SHA256 `3bef5f91b1c20cfc4d5659ef79633404cd9be2f7f7841dbeff841fb9985b61a5`
- vermagic `5.4.86-qgki-g25655b54fb05-dirty SMP preempt mod_unload modversions aarch64`
- `__versions`: 65 entries, `module_layout 0x9b28d0d7`
- 64 undefined symbols, all present in the reconstructed
  `Module.symvers` (12,598 symbols, genksyms over built-in objects);
  `__cfi_check` defined, 38 `.cfi_jt` symbols

## Verification status

**CRC agreement with the real HUAWEI kernel is unproven, and
real-device loading is untested.** The CRCs are genksyms values from
the substitute tree/config above. To prove or correct them, provide
any of: `/proc/config.gz` from the device, the stock vendor modules,
or a `boot.img` link (its kernel `__kcrctab` is the complete table).
If loading fails with `disagrees about version of symbol`, that is a
CRC mismatch against the HUAWEI lineage, not a missing symbol.
