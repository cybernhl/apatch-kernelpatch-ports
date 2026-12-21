# Sony Xperia 10 V (SO-52D) — 5.4.295-qgki-g1da550e1d37c

Device evidence (Sit, 2026-12-18):

- Device: Sony Xperia 10 V (`SO-52D`, pdx235), SM6375 (holi)
- Kernel: `5.4.295-qgki-g1da550e1d37c` (Android 13 out of box,
  upgradable to 14/15)

## Source and config (substitute, unproven)

The stock kernel commit `1da550e1d37c` is not in any public tree we
could locate (fetching it from `sonyxperiadev/kernel` fails), and
there is **no device config dump yet**.

Substitute used by [`../../apatch/build.sh`](../../apatch/build.sh)
(`TARGET=xperia-10-v`, shared with Xperia 5 III):

- Tree: `LineageOS/android_kernel_sony_sm6375`
  `2b9e22c70c074f2a279fecba70d3a3f8825ec759` — the qcom/lineage-20
  side-branch ancestor of `lineage-22.2` at exactly 5.4.295 with
  holi GKI/QGKI fragments (ASB-2025-08 merge; the lineage-22.2
  first-parent line itself jumps 293 → 296, so this commit is
  fetched by SHA). Same SUBLEVEL and platform, not the stock commit.
- Config: the QGKI merge the release string implies —
  `gki_defconfig` + `vendor/holi_GKI.config` +
  `vendor/holi_QGKI.config` (the QGKI fragment itself sets
  `CONFIG_LOCALVERSION="-qgki"`), `LOCALVERSION` overridden to
  `-qgki-g1da550e1d37c` so kernelrelease matches the device
  character-for-character. Effective config saved in
  [`devices/sony-xperia-10-v/`](../../../../devices/sony-xperia-10-v/README.md).
  Key values: `CFI_CLANG=y`, `LTO_CLANG=y`, `SHADOW_CALL_STACK=y`,
  `MODVERSIONS=y`, `KPROBES=y`, `PREEMPT=y`, `MODULE_UNLOAD=y`,
  `SMP=y`.
- Toolchain: clang r383902b1 (same pin as Moto G34/HONOR; Sony's
  exact compiler is unknown without `/proc/version`).
- Patches: the shared Sony 5.4 patch set 0001–0003 in
  [`../../apatch/patches/`](../../apatch/patches/README.md)
  (copied from Moto G34). They apply and build cleanly against this
  tree/config, no Xperia-10-V-specific patch was needed.

## Built module

Reference local build (`bin/` is kept empty in the repo; download the CI-built `.ko` from the GitHub Actions artifact):

- `bin/sony-xperia-10-v-5.4.295-qgki-kernelpatch.ko`, 2,046,328
  bytes, SHA256
  `54ac5253c8ade7abc170734250653151c9361bfb8d26664c5603bec62ac2d3ff`
- vermagic `5.4.295-qgki-g1da550e1d37c SMP preempt mod_unload modversions aarch64`
- `__versions`: 61 entries, `module_layout 0x44da611c`
- `__cfi_check` defined (1,492 bytes), 38 `*.cfi_jt` symbols,
  `__cfi_slowpath` imported; `.gnu.linkonce.this_module` 896 bytes
- 60 undefined symbols, all present in the reconstructed
  `Module.symvers` (12,466 symbols, genksyms over built-in objects)

## Verification status

**CRC agreement with the real Sony kernel is unproven, and
real-device loading is untested.** The CRCs are genksyms values from
the substitute tree/config above. To prove or correct them, provide
any of: `/proc/config.gz` from the device, the stock vendor modules,
or a `boot.img` link (its kernel `__kcrctab` is the complete table).
If loading fails with `disagrees about version of symbol`, that is a
CRC mismatch against the Sony stock lineage, not a missing symbol.
