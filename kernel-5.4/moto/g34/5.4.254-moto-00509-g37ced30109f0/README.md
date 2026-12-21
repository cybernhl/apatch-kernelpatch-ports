# Moto G34 — 5.4.254-moto-00509-g37ced30109f0

Second-device G34 variant. Shared build script, patches and full
evidence record: [`../README.md`](../README.md) and
[`../apatch/patches/README.md`](../apatch/patches/README.md).

- Device: Moto G34 5G (`fogos`), fingerprint
  `motorola/fogos_gn/fogos:14/U1UGS34.23-82-4-5/97ccf-085bc:user/release-keys`
- Build: `TARGET=5.4.254-moto-00509 bash ../apatch/build.sh`
  (legacy alias `TARGET=5.4.254`)
- Prebuilt: `bin/moto-g34-5.4.254-moto-00509-kernelpatch.ko`,
  vermagic `5.4.254-moto-00509-g37ced30109f0 SMP preempt mod_unload
  modversions aarch64`, SHA256
  `512bebe5ffcdce6ade9191c9531a84a2e17f6355d109ce8091a84f9d5d34f6ee`

## Evidence status

- No direct CRC evidence from this exact 00509 kernel yet.
- The nearby 00513 build's `boot.img` kernel `__kcrctab` matches this
  build's 62 CRCs 62/62 (see
  [`../5.4.254-moto-00513-g0ce9abe20871/`](../5.4.254-moto-00513-g0ce9abe20871/README.md));
  same SUBLEVEL and config series make identical CRCs very likely,
  but the 00509 device itself still stands on real-device loading.
- Config is borrowed from the 274 device dump (no 254 dump exists),
  cross-checked against 254 config fragments; see `../README.md`.
