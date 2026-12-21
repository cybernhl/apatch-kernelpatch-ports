# HONOR X9a 5G (RMO-NX1) — 5.4.274-qgki-g6bced53b6b8b

Device evidence (Sit, 2026-12-18):

- Device: HONOR X9a 5G (`RMO-NX1`), SM6375 Snapdragon 695 (holi)
- Build: MagicOS 7.1.0.337(C185E7R2P4), Android 13
- Fingerprint: `HONOR/RMO-NX1/HNRMO-Q:13/HONORRMO-N21/7.1.0.337C185E7R2P4:user/release-keys`
- Kernel: `5.4.274-qgki-g6bced53b6b8b`

## Source and config (substitute, unproven)

HONOR does not publish this kernel source: no official HONOR kernel
repository was found, and commit `6bced53b6b8b` is not in any public
tree we could locate. There is also **no device config dump yet** —
that is the biggest gap for this target.

Substitute used by [`../apatch/build.sh`](../apatch/build.sh):

- Tree: MotorolaMobilityLLC/kernel-msm `e76be71acd1874090dd2c4ff0cc6d2c39c13fc56`
  (closest published same-SUBLEVEL 5.4.274 holi tree; same tree as the
  Moto G34 00501 variant).
- Config: the QGKI merge the release string implies —
  `gki_defconfig` + `vendor/holi_GKI.config` + `vendor/holi_QGKI.config`
  (the QGKI fragment itself sets `CONFIG_LOCALVERSION="-qgki"`),
  `LOCALVERSION` overridden to `-qgki-g6bced53b6b8b` so kernelrelease
  matches the device character-for-character. Effective config saved in
  [`devices/honor-x9a/`](../../../../devices/honor-x9a/README.md).
  Key values: `CFI_CLANG=y`, `LTO_CLANG=y`, `SHADOW_CALL_STACK=y`,
  `MODVERSIONS=y`, `KPROBES=y`, `PREEMPT=y`, `MODULE_UNLOAD=y`, `SMP=y`.
- Toolchain: clang r383902b1 (same pin as Moto G34; HONOR's exact
  compiler is unknown without `/proc/version`).
- Patches: the Moto G34 5.4 patch set 0001–0003, copied to
  [`../apatch/patches/`](../apatch/patches/README.md); they apply and
  build cleanly against this tree/config, no HONOR-specific patch was
  needed. Rationale lives in the patches README.

## Built module

Reference local build (`bin/` is kept empty in the repo; download the CI-built `.ko` from the GitHub Actions artifact):

- `bin/honor-x9a-5.4.274-qgki-kernelpatch.ko`, 2,044,808 bytes,
  SHA256 `f898b225f3f25d00c67068870b26172a42bf964431e821ad42f60223507ec548`
- vermagic `5.4.274-qgki-g6bced53b6b8b SMP preempt mod_unload modversions aarch64`
- `__versions`: 62 entries, `module_layout 0xfe3c41cc`
  (coincidentally the same value as the Moto G34 vendor kernel)
- 61 undefined symbols, all present in the reconstructed
  `Module.symvers` (12,356 symbols, genksyms over built-in objects)

## Verification status

**CRC agreement with the real HONOR kernel is unproven, and
real-device loading is untested.** The CRCs are genksyms values from
the substitute tree/config above. To prove or correct them, provide
any of: `/proc/config.gz` from the device, the stock vendor modules,
or a `boot.img` link (its kernel `__kcrctab` is the complete table).
If loading fails with `disagrees about version of symbol`, that is a
CRC mismatch against the HONOR lineage, not a missing symbol.
