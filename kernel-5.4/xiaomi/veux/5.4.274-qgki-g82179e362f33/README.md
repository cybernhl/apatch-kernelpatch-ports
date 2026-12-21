# Xiaomi veux — 5.4.274-qgki-g82179e362f33

Device evidence:

- Device: Redmi Note 11 Pro 5G / POCO X4 Pro 5G (`veux`),
  SM6375 (holi)
- Kernel: `5.4.274-qgki-g82179e362f33`

## Source and config (substitute, unproven)

Xiaomi's official MiCode source for this device is only the
`veux-r-oss` branch (head `61397e524093d1ccb94769b5460825e2eaf8871e`,
Makefile 5.4.134), which is not the device kernel; the device commit
`82179e362f33` is not published. There is also **no device config
dump yet**, so the config below is inferred — that is the biggest
gap for this target.

Substitute used by [`../apatch/build.sh`](../apatch/build.sh):

- Tree: MotorolaMobilityLLC/kernel-msm `e76be71acd1874090dd2c4ff0cc6d2c39c13fc56`
  (closest published same-SUBLEVEL 5.4.274 holi tree).
- Config: the QGKI merge the release string implies —
  `gki_defconfig` + `vendor/holi_GKI.config` + `vendor/holi_QGKI.config`
  (the QGKI fragment itself sets `CONFIG_LOCALVERSION="-qgki"`),
  `LOCALVERSION` overridden to `-qgki-g82179e362f33` so kernelrelease
  matches the device character-for-character. Effective config saved in
  [`devices/xiaomi-veux/`](../../../../devices/xiaomi-veux/README.md).
  Key values: `CFI_CLANG=y`, `LTO_CLANG=y`, `SHADOW_CALL_STACK=y`,
  `MODVERSIONS=y`, `KPROBES=y`, `PREEMPT=y`, `MODULE_UNLOAD=y`, `SMP=y`.
- Toolchain: clang r383902b1 (pinned for this 5.4 holi substitute
  tree; Xiaomi's exact compiler is unknown without `/proc/version`).
- Patches: the existing 5.4 holi patch set 0001–0003, copied to
  [`../apatch/patches/`](../apatch/patches/README.md); they apply and
  build cleanly against this tree/config, no veux-specific patch was
  needed. Rationale lives in the patches README.

## Built module

Reference local build (`bin/` is kept empty in the repo; download the CI-built `.ko` from the GitHub Actions artifact):

- `bin/xiaomi-veux-5.4.274-qgki-kernelpatch.ko`, 2,069,192 bytes,
  SHA256 `c8b00957fe98080e49fd93f862e2aa901d1fdb13c51d30ff268857d3f910f769`
- vermagic `5.4.274-qgki-g82179e362f33 SMP preempt mod_unload modversions aarch64`
- `__versions`: 62 entries, `module_layout 0xfe3c41cc`
- 61 undefined symbols, all present in the reconstructed
  `Module.symvers` (12,356 symbols, genksyms over built-in objects)

## Verification status

**CRC agreement with the real veux kernel is unproven, and
real-device loading is untested.** The config is an inferred QGKI
merge (no device config dump) and the CRCs are genksyms values from
the substitute tree/config above. To prove or correct them, provide
any of: `/proc/config.gz` from the device, the stock vendor modules,
or a `boot.img` link (its kernel `__kcrctab` is the complete table).
If loading fails with `disagrees about version of symbol`, that is a
CRC mismatch against the veux lineage, not a missing symbol; check
dmesg for unknown symbol / symbol version / CFI first.
