# Moto G34 — 5.4.254-moto-00509-g37ced30109f0

Second-device G34 variant. Shared build script, patches and full
evidence record: [`../README.md`](../README.md) and
[`../apatch/patches/README.md`](../apatch/patches/README.md).

- Device: Moto G34 5G (`fogos`), fingerprint
  `motorola/fogos_gn/fogos:14/U1UGS34.23-82-4-5/97ccf-085bc:user/release-keys`
- Build: `TARGET=5.4.254-moto-00509 bash ../apatch/build.sh`
  (legacy alias `TARGET=5.4.254`)
- Local build output (`bin/` kept empty in repo; CI `.ko` from the Actions artifact): `bin/moto-g34-5.4.254-moto-00509-kernelpatch.ko`,
  vermagic `5.4.254-moto-00509-g37ced30109f0 SMP preempt mod_unload
  modversions aarch64`, SHA256
  `512bebe5ffcdce6ade9191c9531a84a2e17f6355d109ce8091a84f9d5d34f6ee`

## Evidence status

- Direct CRC evidence since 2026-12-21: Sit supplied this variant's
  `boot.img`; its kernel `__kcrctab` (13,350 entries, module_layout
  `0xfe3c41cc`) matches this build's 62 CRCs **62/62**, upgrading the
  earlier inference from the sibling 00513 build to direct proof.
  Evidence: `devices/moto-g34/fogos-5.4.254-moto-00509-g37ced30109f0-config`
  (IKCONFIG, 6,655 lines) and
  `devices/moto-g34/moto-g34-5.4.254-moto-00509-Module.symvers`.
- The 00509 and 00513 symvers tables are identical in symbols, CRCs
  and export types.
- Real-device loading is still unverified.
