# Xiaomi sunstone (Redmi 22101317C) device evidence

- Model: 22101317C / sunstone (holi, Snapdragon 480 / 480+ 5G)
- Android: 13, V14.0.6.0.TMQMIXX
- Fingerprint:
  `Redmi/sunstone/sunstone:13/TKQ1.221013.002/V14.0.6.0.TMQMIXX:user/release-keys`
- Kernel: `5.4.233-qgki-gfd9e0cbf9fc3`, clang 11.0.2 Android 6877366
  (r383902b1); `CONFIG_MODULE_SIG` not set
- `sunstone-5.4.233-config`: real device `/proc/config.gz` dump
  (6,658 lines; CFI_CLANG/LTO_CLANG/SHADOW_CALL_STACK/MODVERSIONS/
  KPROBES/PREEMPT/MODULE_UNLOAD all `=y`)
- `vermagic.txt`: stock vendor module vermagic, exact
- `Module.symvers`: **complete kernel `__kcrctab`** (13,573 symbols:
  7,457 `EXPORT_SYMBOL` + 6,116 `EXPORT_SYMBOL_GPL`, 5-field format
  with namespace), extracted 2026-12-23 from the official
  V14.0.6.0.TMQMIXM firmware `boot.img` (see firmware source below).
  The boot kernel release is exactly
  `5.4.233-qgki-gfd9e0cbf9fc3` and its IKCONFIG is identical to the
  device config dump above, so the table is this variant's own.
  `module_layout 0x9e5a19ee`. Cross-check against the earlier union
  of `__versions` across the 39 stock vendor modules (1,485 symbols):
  the 1,049 union symbols that are vmlinux exports match this table
  1,049/1,049; the other 436 are exports of vendor modules
  themselves, not vmlinux, and correctly absent here. A previous
  version of this file (3,349 lines, CRCs all `0x00000000`, garbage
  symbol names) was a failed extraction and was replaced 2026-12-22.
- Firmware source: official Xiaomi package
  `sunstone_global_images_V14.0.6.0.TMQMIXM_20231102.0000.00_13.0_global_37cabef240.tgz`
  (MD5 prefix `37cabef240` in the file name) / recovery
  `miui_SUNSTONEGlobal_V14.0.6.0.TMQMIXM_5e7ecd5eec_13.0.zip`,
  located via the [Xiaomi Firmware Updater](https://xmfirmwareupdater.com/miui/)
  index, which links Xiaomi's own servers; codename, version and
  MD5 prefix were verified, and only the `boot` partition was
  range-fetched from the recovery payload. Note the device reports
  incremental `V14.0.6.0.TMQMIXX` while the official global package
  is `TMQMIXM`; the boot kernel release and IKCONFIG match the
  device exactly, which is what the CRC evidence rests on. See
  [`docs/firmware-sources.md`](../../docs/firmware-sources.md).
- The same dump's `5.4-gki/` batch (196 modules,
  `module_layout 0x1e5b7ab7`) is GKI-config and must not be applied to
  this vendor kernel.

Build target:
[`kernel-5.4/xiaomi/sunstone/`](../../kernel-5.4/xiaomi/sunstone/5.4.233-qgki-gfd9e0cbf9fc3/README.md).
