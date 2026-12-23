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

## 7.1.0.227 firmware evidence (5.4.233, no build yet)

Extracted 2026-12-21 from the complete `image/boot.img`
(SHA256 `a636e323c561a9d4da68ee7663fb0eefead0ee515af973eb597ff4d9794d58cc`)
inside the `Honor_X9A_RMO-NX1_7.1.0.227_C185E7R2P4` Dload package.
This is **not** the 7.1.0.337 device kernel above; its values must
not be applied to the 5.4.274 build.

- `honor-x9a-5.4.233-qgki-config` — IKCONFIG extracted from the
  firmware kernel `5.4.233-qgki-g6a3d793a5c92` (clang r383902b1;
  `LOCALVERSION="-qgki"`, `LOCALVERSION_AUTO=y`,
  `MODULE_SIG_FORCE=y`).
- `honor-x9a-5.4.233-qgki-Module.symvers` — full `__kcrctab` table
  extracted from the same firmware kernel (13,957 symbols:
  7,800 EXPORT_SYMBOL + 6,157 EXPORT_SYMBOL_GPL;
  `module_layout 0xb5db1659`; 5-column modpost format including
  namespace — 15 `VFS_internal_...` + 25 `USB_STORAGE` entries,
  re-extracted from the firmware kernel 2026-12-23, CRCs unchanged).
  Unlike the reconstructed 274 table,
  this one is direct stock-kernel evidence, so a future 233 build
  can have its CRCs proven against it.
- `vermagic.txt` second line — 233 vermagic derived from the exact
  release string plus the config's SMP/PREEMPT/MODULE_UNLOAD/
  MODVERSIONS flags; not read from a stock 233 module.

No 5.4.233 build or CI job exists yet.
