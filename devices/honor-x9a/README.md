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
- `honor-x9a-5.4.274-qgki-Module.symvers` — **stock `__kcrctab` table
  extracted from the MagicOS 7.1.0.337 `vmlinux.elf`** (60,671,946
  bytes, SHA256
  `dd7f9e6faa5d8653dc3fde194ca3cd455b565a0a60d517f90c717b014dc91082`)
  by `../../tools/extract_stock_symvers.py`: 13,978 symbols
  (7,808 `EXPORT_SYMBOL` + 6,170 `EXPORT_SYMBOL_GPL`, 40 namespaced
  entries carried over from the 5.4.233 stock table),
  `module_layout 0xb65e8913`. This replaces the earlier genksyms
  reconstruction from the substitute tree (13,283 symbols,
  `module_layout 0x38282f57`, only ~29.1% match against stock).
  Static blind check against the stock CRCs now matches 65/65
  `__versions` entries, but the kernel still enforces
  `CONFIG_MODULE_SIG_FORCE=y` (`sig_enforce=1`) so an unsigned
  module is rejected with `-1 EKEYREJECTED` at load time.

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
