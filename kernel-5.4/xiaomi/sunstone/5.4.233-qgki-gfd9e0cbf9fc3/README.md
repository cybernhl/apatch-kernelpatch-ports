# Redmi 22101317C (sunstone) — 5.4.233-qgki-gfd9e0cbf9fc3

Device evidence (Sit, 2026-12-22):

- Device: Redmi 22101317C (`sunstone`), holi (Snapdragon 480 / 480+ 5G)
- Android 13, V14.0.6.0.TMQMIXX, fingerprint
  `Redmi/sunstone/sunstone:13/TKQ1.221013.002/V14.0.6.0.TMQMIXX:user/release-keys`
- Kernel: `5.4.233-qgki-gfd9e0cbf9fc3`, clang 11.0.2 Android 6877366
  (r383902b1), real `/proc/config.gz` dump and 39 stock vendor
  modules (plus the 196-module `5.4-gki/` batch, GKI-config,
  `module_layout 0x1e5b7ab7` — not applied) in
  [`devices/xiaomi-sunstone/`](../../../../devices/xiaomi-sunstone/README.md)

## Source and config (substitute tree, device config)

Xiaomi publishes sunstone source only as
`MiCode/Xiaomi_Kernel_OpenSource` branch `sunstone-u-oss` (Android U),
head `d68289b3e7d7a6b8e07a75360a5a67a88b678b07` = SUBLEVEL 289, a
squashed vendor drop; no published 5.4.233 sunstone commit exists and
the device commit `fd9e0cbf9fc3` is not in that repo. Substitute used
by [`../apatch/build.sh`](../apatch/build.sh): that sunstone vendor
tree (same device config lineage) with Makefile `SUBLEVEL` set to 233
so kernelrelease and `LINUX_VERSION_CODE` match the device, the real
device config dump (only 20 device items are dropped by
`olddefconfig` on this tree, besides the `LOCALVERSION` override),
and the exact device compiler clang r383902b1. Headers remain the 289
drop's, so genksyms CRCs alone would not all match the device —
57 reconstructed-symvers values differed from the stock vendor union
and were overridden with the proven union values before modpost
(`module_layout 0x9e5a19ee` already matched naturally).

Patches 0001–0005 are the shared 5.4 set (see
[`../apatch/patches/`](../apatch/patches/README.md)); every tree fact
they rely on was re-verified against the substitute tree
(unexported `kallsyms_lookup_name`/`__flush_dcache_area`/
`__set_fixmap`/`find_get_task_by_vpid`, `kernel_read` in
`ANDROID_GKI_VFS_EXPORT_ONLY`, backported `fallthrough`, no `PTE_GP`).

## Built module

Reference local build (`bin/` is kept empty in the repo; download the
CI-built `.ko` from the GitHub Actions artifact):

- `xiaomi-sunstone-5.4.233-qgki-kernelpatch.ko`, 2,483,704 bytes,
  SHA256 `4bf042b9614394be79f2a46692a3ff0bd807ee5eda018203ee673586e1ce2589`
- vermagic `5.4.233-qgki-gfd9e0cbf9fc3 SMP preempt mod_unload modversions aarch64`
- `__versions`: 66 entries; **66/66 match the complete `__kcrctab`**
  extracted 2026-12-23 from the official V14.0.6.0.TMQMIXM firmware
  `boot.img` (kernel release exact, IKCONFIG identical to the device
  dump; see [`devices/xiaomi-sunstone/`](../../../../devices/xiaomi-sunstone/README.md)).
  This settles the 24 entries the stock vendor union did not cover
  (`__flush_icache_range`, `__put_cred`, `call_rcu`, `commit_creds`,
  `filp_close`, `filp_open`, `find_task_by_vpid`, `iterate_dir`,
  `kernel_read`, `kernel_write`, `kstrdup`, `kvfree`,
  `kvmalloc_node`, `prepare_creds`, `prepare_kernel_cred`,
  `probe_kernel_write`, `register_kprobe`,
  `security_secctx_to_secid`, `strncpy_from_user`, `strndup_user`,
  `strscpy`, `unregister_kprobe`, `vfs_fsync`, `vfs_llseek`) — all
  24 genksyms values were already correct, so the `.ko` did not need
  a rebuild
- 65 undefined symbols, all in the reconstructed `Module.symvers`
  (13,388 symbols); CFI: `__cfi_check` defined, `__cfi_slowpath`
  imported, 38 `.cfi_jt` symbols; this_module 896 B

## Verification status

All 66 CRCs are proven against the official firmware kernel's
complete `__kcrctab`; real-device loading is **unverified**.
`CONFIG_MODULE_SIG` is not set on the device, so no signature
rejection is expected.
