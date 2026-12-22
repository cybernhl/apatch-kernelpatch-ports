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
- `Module.symvers`: **union of `__versions` across the 39 stock vendor
  modules** from `/vendor/lib/modules/` (Sit, 2026-12-22), parsed as
  64-byte `modversion_info` entries: 1,485 symbols, 0 conflicts,
  `module_layout 0x9e5a19ee`. This is not the complete kernel
  `__kcrctab` — symbols no stock vendor module imports are absent, and
  the export type column is not recorded by `__versions`. A previous version of
  this file (3,349 lines, CRCs all `0x00000000`, garbage symbol names)
  was a failed extraction and was replaced 2026-12-22.
- The same dump's `5.4-gki/` batch (196 modules,
  `module_layout 0x1e5b7ab7`) is GKI-config and must not be applied to
  this vendor kernel.

Build target:
[`kernel-5.4/xiaomi/sunstone/`](../../kernel-5.4/xiaomi/sunstone/5.4.233-qgki-gfd9e0cbf9fc3/README.md).
