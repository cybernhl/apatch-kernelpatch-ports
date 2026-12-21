# Sony Xperia 5 III (SOG05) — 5.4.210-qgki-g55a0c74ba38a

Device evidence (Sit, 2026-12-18):

- Device: Sony Xperia 5 III (`SOG05`, pdx214), SM8350 (lahaina)
- Kernel: `5.4.210-qgki-g55a0c74ba38a`, Android 13 stock
  (61.2.D.0.153 in public records)

## Source and config (substitute, unproven)

The stock kernel commit `55a0c74ba38a` is not in any public tree we
could locate (fetching it from `sonyxperiadev/kernel` fails), and
there is **no device config dump yet**.

Substitute used by [`../../apatch/build.sh`](../../apatch/build.sh)
(`TARGET=xperia-5-iii`, shared with Xperia 10 V):

- Tree: Sony official Open Devices kernel
  `sonyxperiadev/kernel` `775d4ad9848086439b59acc12d87a20f269c6663`
  (branch `aosp/LA.UM.9.16.r1`), which is exactly 5.4.210
  Sagami/lahaina — same SUBLEVEL and platform, not the stock commit.
- Config: the QGKI merge the release string implies —
  `gki_defconfig` + `vendor/lahaina_GKI.config` +
  `vendor/lahaina_QGKI.config` (the QGKI fragment itself sets
  `CONFIG_LOCALVERSION="-qgki"`), `LOCALVERSION` overridden to
  `-qgki-g55a0c74ba38a` so kernelrelease matches the device
  character-for-character. `CONFIG_UAPI_HEADER_TEST` (enabled by the
  lahaina fragment) is disabled in build.sh: its host hdrtest fails
  on modern glibc and it does not affect module ABI. Effective
  config saved in
  [`devices/sony-xperia-5-iii/`](../../../../devices/sony-xperia-5-iii/README.md).
  Key values: `CFI_CLANG=y`, `LTO_CLANG=y`, `SHADOW_CALL_STACK=y`,
  `MODVERSIONS=y`, `KPROBES=y`, `PREEMPT=y`, `MODULE_UNLOAD=y`,
  `SMP=y`.
- Toolchain: clang r383902b1 (same pin as Moto G34/HONOR; Sony's
  exact compiler is unknown without `/proc/version`).
- Patches: the shared Sony 5.4 patch set 0001–0003 in
  [`../../apatch/patches/`](../../apatch/patches/README.md)
  (copied from Moto G34; key export assumptions re-checked against
  this tree, see patches README). They apply and build cleanly, no
  Xperia-5-III-specific patch was needed.

## Built module

Reference local build (`bin/` is kept empty in the repo; download the CI-built `.ko` from the GitHub Actions artifact):

- `bin/sony-xperia-5-iii-5.4.210-qgki-kernelpatch.ko`, 2,065,608
  bytes, SHA256
  `24efc27bfdd9805d49cef2268e32f6ad6f46b4f465bfd13c7e9031369a2c3fc1`
- vermagic `5.4.210-qgki-g55a0c74ba38a SMP preempt mod_unload modversions aarch64`
- `__versions`: 62 entries, `module_layout 0x7f3c5d5e`
- `__cfi_check` defined (1,492 bytes), 38 `*.cfi_jt` symbols,
  `__cfi_slowpath` imported; `.gnu.linkonce.this_module` 896 bytes
- 61 undefined symbols, all present in the reconstructed
  `Module.symvers` (12,180 symbols, genksyms over built-in objects)

## Verification status

**CRC agreement with the real Sony kernel is unproven, and
real-device loading is untested.** The CRCs are genksyms values from
the substitute tree/config above. To prove or correct them, provide
any of: `/proc/config.gz` from the device, the stock vendor modules,
or a `boot.img` link (its kernel `__kcrctab` is the complete table).
If loading fails with `disagrees about version of symbol`, that is a
CRC mismatch against the Sony stock lineage, not a missing symbol.
