# Moto G34 — 5.4.254-moto-00513-g0ce9abe20871

G34 variant for the 00513 kernel build, known from a shared
`boot.img` (kernel version string
`Linux 5.4.254-moto-00513-g0ce9abe20871`). Shared build script,
patches and full evidence record: [`../README.md`](../README.md) and
[`../apatch/patches/README.md`](../apatch/patches/README.md).

- Build: `TARGET=5.4.254-moto-00513 bash ../apatch/build.sh`
- Local build output (`bin/` kept empty in repo; CI `.ko` from the Actions artifact): `bin/moto-g34-5.4.254-moto-00513-kernelpatch.ko`,
  vermagic `5.4.254-moto-00513-g0ce9abe20871 SMP preempt mod_unload
  modversions aarch64`, SHA256
  `391dda0f619f68a01e5e96b65f0fc5fa3a0a9ed5b500283c68e3d663e6005b17`
- This variant shares the 00509 substitute kernel tree
  (`3f16e8ceb230d7932edd4a4b83585586eb1ea57c`) and the borrowed 274
  device config; only `LOCALVERSION` differs, so kernelrelease and
  vermagic match the 00513 kernel character-for-character. Symbol
  CRCs are identical to the 00509 build's.

## Evidence status

- This build's `boot.img` kernel `__kcrctab` (7273 `EXPORT_SYMBOL` +
  6077 `EXPORT_SYMBOL_GPL` = 13350 CRCs) matches the module's 62
  `__versions` entries **62/62**, `module_layout` = `0xfe3c41cc`
  (same as 5.4.274). A full reconstructed `Module.symvers` (13350
  lines, SHA256
  `0fb0b885bb9e82b09c225c4c4053a83e4aaa582ea83738fba35a425ae2c3ff02`)
  was delivered separately and is not committed here.
- Real-device loading on a 00513 unit: still to be confirmed. Note
  the 00509 and 00513 `.ko` files are not interchangeable despite
  identical CRCs — vermagic differs.
