# HONOR X9a 5G (RMO-NX1) device evidence

- `vermagic.txt` — full module vermagic for kernel
  `5.4.274-qgki-g6bced53b6b8b` (MagicOS 7.1.0.337(C185E7R2P4),
  Android 13, SM6375/holi).
- `honor-x9a-5.4.274-qgki-config` — **real device dump** of
  `/proc/config.gz` from the 7.1.0.337 device, supplied 2026-12-21
  (7,239 lines; `LOCALVERSION="-qgki"`, `MODULE_SIG_FORCE=y`,
  `JUMP_LABEL`/`DEBUG_FS`/`UNMAP_KERNEL_AT_EL0` off — all differing
  from the earlier inferred QGKI merge config, which it replaces as
  the build input). HONOR still publishes no kernel source, so the
  substitute Motorola holi tree `e76be71a` is used; 456 HONOR-only
  config symbols have no Kconfig there and drop out in olddefconfig.
- `honor-x9a-5.4.274-qgki-Module.symvers` — reconstructed from
  genksyms CRCs of the substitute tree + device config (13,283
  symbols, `module_layout 0x38282f57`; the QGKI-merge build had
  `0xfe3c41cc`). **Still unproven against the real HONOR kernel**
  until checked against a 337 `boot.img` `__kcrctab` or vendor stock
  modules, or the module loads. The two stock modules supplied with
  the config came from `/vendor/lib/modules/5.4-gki/` (GKI modules,
  vermagic without `-qgki`, `module_layout 0x1e5b7ab7`) and are not
  vendor-kernel CRC evidence.

See [`kernel-5.4/honor/x9a/`](../../kernel-5.4/honor/x9a/5.4.274-qgki-g6bced53b6b8b/README.md)
for the full target record.
