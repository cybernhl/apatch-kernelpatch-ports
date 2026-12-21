# POCO X5 5G (moonstone) — 5.4.191-qgki-gfb167cf72fb4

Device evidence (Sit, 2026-12-18):

- Device: POCO X5 5G (`moonstone`), SM6375 Snapdragon 695 (holi)
- Kernel: `5.4.191-qgki-gfb167cf72fb4`
- Android Security Patch: 2026-10-01

## Source and config (substitute, unproven)

Xiaomi publishes moonstone kernel source as
`MiCode/Xiaomi_Kernel_OpenSource` branch `moonstone-s-oss` (Android S),
whose head `8822527dced9f7f136c8fcc07ff63646d3f2f1b0` ("Kernel: Xiaomi
kernel changes for POCO X5 5G Android S") is exactly SUBLEVEL 191 — the
same sublevel as the device kernel. The device commit `fb167cf72fb4`
itself is **not in that repo** (GitHub API, checked 2026-12-18: "No
commit found for SHA: fb167cf72fb4"), and no newer moonstone branch
exists (`moonstone-s-oss` is the only moonstone branch;
`sunstone-u-oss` is 5.4.289). The s-oss head is therefore the closest
published same-SUBLEVEL holi tree for this device. There is also **no
device config dump yet**.

Substitute used by [`../apatch/build.sh`](../apatch/build.sh):

- Tree: MiCode/Xiaomi_Kernel_OpenSource `moonstone-s-oss`
  `8822527dced9f7f136c8fcc07ff63646d3f2f1b0` (5.4.191).
- Config: the QGKI merge the release string implies —
  `gki_defconfig` + `vendor/holi_GKI.config` +
  `vendor/holi_QGKI.config` + `vendor/moonstone_GKI.config` +
  `vendor/moonstone_QGKI.config`. `moonstone_QGKI.config` itself sets
  `CONFIG_LOCALVERSION="-qgki"` (the `holi_QGKI` fragment sets
  `"-perf"` and is overridden by it), matching the device release;
  `LOCALVERSION` is then overridden to `-qgki-gfb167cf72fb4` so
  kernelrelease matches the device character-for-character. Effective
  config saved in
  [`devices/xiaomi-moonstone/`](../../../../devices/xiaomi-moonstone/README.md).
  Key values: `CFI_CLANG=y`, `LTO_CLANG=y`, `SHADOW_CALL_STACK=y`,
  `MODVERSIONS=y`, `KPROBES=y`, `PREEMPT=y`, `MODULE_UNLOAD=y`,
  `SMP=y`.
- Toolchain: clang r383902b1 (same pin as Moto G34 / HONOR X9a; the
  moonstone-s-oss `build.config.common` pins clang-r416183b and the
  device compiler is unknown without `/proc/version`).
- Patches: the Moto G34 5.4 patch set 0001–0003, copied to
  [`../apatch/patches/`](../apatch/patches/README.md); every tree fact
  they rely on was re-verified against the moonstone 5.4.191 tree
  (unexported `kallsyms_lookup_name`/`__flush_dcache_area`/
  `__set_fixmap`/`find_get_task_by_vpid`, `kernel_read` in
  `ANDROID_GKI_VFS_EXPORT_ONLY`, backported `fallthrough`, no
  `PTE_GP`), they apply and build cleanly, and no moonstone-specific
  patch was needed. Rationale lives in the patches README.

## Built module

Reference local build (`bin/` is kept empty in the repo; download the CI-built `.ko` from the GitHub Actions artifact):

- `bin/xiaomi-moonstone-5.4.191-qgki-kernelpatch.ko`, 2,051,896 bytes,
  SHA256 `d5e67207ccf4a0f566e5f9d1443c35d28f363a2a53d82ebad9213588d948b0d0`
- vermagic `5.4.191-qgki-gfb167cf72fb4 SMP preempt mod_unload modversions aarch64`
- `__versions`: 63 entries (62 undefined symbols + `module_layout`),
  `module_layout 0x9e5a19ee`
- 62 undefined symbols, all present in the reconstructed
  `Module.symvers` (12,540 symbols, genksyms over built-in objects)
- CFI: `__cfi_check` defined, 38 `.cfi_jt` symbols;
  `import_ns=ANDROID_GKI_VFS_EXPORT_ONLY` in modinfo

## Verification status

**CRC agreement with the real device kernel is unproven, and
real-device loading is untested.** The CRCs are genksyms values from
the substitute tree/config above; the device kernel
(`fb167cf72fb4`, security patch 2026-10-01) is years newer than the
Android S source drop even though SUBLEVEL matches. To prove or
correct them, provide any of: `/proc/config.gz` from the device, the
stock vendor modules, or a `boot.img` link (its kernel `__kcrctab` is
the complete table). If loading fails with `disagrees about version
of symbol`, that is a CRC mismatch against the device lineage, not a
missing symbol.
