# HONOR X9a 5G (RMO-NX1) — 5.4.274-qgki-g6bced53b6b8b

Device evidence (Sit, 2026-12-18):

- Device: HONOR X9a 5G (`RMO-NX1`), SM6375 Snapdragon 695 (holi)
- Build: MagicOS 7.1.0.337(C185E7R2P4), Android 13
- Fingerprint: `HONOR/RMO-NX1/HNRMO-Q:13/HONORRMO-N21/7.1.0.337C185E7R2P4:user/release-keys`
- Kernel: `5.4.274-qgki-g6bced53b6b8b` (compiled with Android Clang
  r383902b1 / 6877366, Clang 11.0.2, confirmed from `/proc/version`)
- vermagic: `5.4.274-qgki-g6bced53b6b8b SMP preempt mod_unload modversions aarch64`

## Source and config (substitute) with real device config

HONOR does not publish this kernel source: no official HONOR kernel
repository was found, and commit `6bced53b6b8b` is not in any public
tree we could locate. The config side is solved: the real device
`/proc/config.gz` dump (7.1.0.337) was supplied 2026-12-21 and is
stored at
[`devices/honor-x9a/honor-x9a-5.4.274-qgki-config`](../../../../devices/honor-x9a/honor-x9a-5.4.274-qgki-config)
(7,239 lines, SHA256
`43e76614c7836cc820ab95c20674b7b2b9a7441e222d50e30dd47ec21046f6fc`,
verified identical to the IKCONFIG extracted from the stock
`vmlinux.elf`). Key values: `CFI_CLANG=y`, `LTO_CLANG=y`,
`SHADOW_CALL_STACK=y`, `MODVERSIONS=y`, `KPROBES=y`, `PREEMPT=y`,
`MODULE_UNLOAD=y`, `SMP=y`, `MODULE_SIG=y`, `MODULE_SIG_FORCE=y`,
`MODULE_SIG_ALL=y`, `MODULE_SIG_KEY="honor_signing_key.pem"`.

Substitute source used by [`../apatch/build.sh`](../apatch/build.sh):

- Tree: MotorolaMobilityLLC/kernel-msm `e76be71acd1874090dd2c4ff0cc6d2c39c13fc56`
  (closest published same-SUBLEVEL 5.4.274 holi tree; same tree as the
  Moto G34 00501 variant).
- `LOCALVERSION` overridden to `-qgki-g6bced53b6b8b` so kernelrelease
  matches the device character-for-character.
- Toolchain: Android clang r383902b1 (6877366).
- Patches: `../apatch/patches/0001`–`0005`.

## Stock CRC evidence (real 7.1.0.337 vmlinux.elf)

The real HONOR kernel's `__kcrctab` / `__kcrctab_gpl` arrays were
extracted from the stock MagicOS 7.1.0.337 `vmlinux.elf` (60,671,946
bytes, SHA256
`dd7f9e6faa5d8653dc3fde194ca3cd455b565a0a60d517f90c717b014dc91082`,
sourced from user `xDoziac`'s 7.1.0.337 dump) by
[`tools/extract_stock_symvers.py`](../../../../tools/extract_stock_symvers.py)
into
[`devices/honor-x9a/honor-x9a-5.4.274-qgki-Module.symvers`](../../../../devices/honor-x9a/honor-x9a-5.4.274-qgki-Module.symvers):

- 13,978 exported symbols: 7,808 `EXPORT_SYMBOL` + 6,170
  `EXPORT_SYMBOL_GPL`
- 40 namespaced entries (15 `VFS_internal_I_am_really_a_filesystem_and_am_NOT_a_driver`
  + 25 `USB_STORAGE`), carried over from the proven 5.4.233 stock
  table (namespaces cannot be read from the zeroed `__ksymtab` data in
  the dump)
- `module_layout 0xb65e8913` (replaces the previous genksyms value
  `0x38282f57` from the substitute tree; that reconstruction had only
  ~29.1% CRC agreement with stock)
- Parsed CRCs were cross-checked 13,978/13,978 against the previously
  recovered stock CRC map.

`build.sh` now copies this stock `Module.symvers` into the kbuild
output and uses it for `__versions`; the old genksyms reconstruction
remains only as `USE_GENKSYMS_SYMVERS=1` fallback.

## Built module

Prebuilt module shipped in DirtyFrag:
`app/src/main/jniLibs/arm64-v8a/honor-x9a-5.4.274-qgki-kernelpatch.so`

- 2,590,576 bytes, SHA256
  `5c73cf7fcc7f78fff271e07f28b48c080283cb88b90a23f8b7b2b78c3747ed8a`
- vermagic `5.4.274-qgki-g6bced53b6b8b SMP preempt mod_unload modversions aarch64`
- `__versions`: 65 entries, all 65 now match stock `__kcrctab`
  (18 entries were patched on 2026-12-29: `module_layout`,
  `commit_creds`, `prepare_creds`, `prepare_kernel_cred`,
  `__put_cred`, `__put_task_struct`, `find_task_by_vpid`,
  `mutex_lock`, `mutex_unlock`, `kmalloc_caches`,
  `kmem_cache_alloc_trace`, `kernel_read`, `kernel_write`,
  `filp_open`, `filp_close`, `vfs_llseek`, `vfs_fsync`, `iterate_dir`)
- 64 undefined symbols, all present in stock exports and in the real
  stock kallsyms (198,122 entries)
- Clang CFI metadata present (`__cfi_check`, `__cfi_slowpath`), `this_module` 896 bytes

## Verification status

**Static blind verification established 2026-12-29: PASS** (vermagic
exact, 65/65 CRCs match stock `__kcrctab`, all undefined symbols
resolve and have CRC entries, byte diff limited to the 18 CRC fields).

**Runtime on a real stock device is still expected to be blocked by
`CONFIG_MODULE_SIG_FORCE=y` (`sig_enforce=1`).** The module is
unsigned, so `insmod` / `init_module(2)` (including
`apd late-load --module`) will be rejected with `-1 EKEYREJECTED`
("module verification failed: signature and/or required key missing")
unless `sig_enforce` is zeroed in kernel memory or `mod_verify_sig()`
is bypassed first. A real Honor X9a is still needed for end-to-end
confirmation.
