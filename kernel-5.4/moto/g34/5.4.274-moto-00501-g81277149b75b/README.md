# Moto G34 — 5.4.274-moto-00501-g81277149b75b

Primary G34 variant. Shared build script, patches and full evidence
record: [`../README.md`](../README.md) and
[`../apatch/patches/README.md`](../apatch/patches/README.md).

- Device: Moto G34 5G (`fogos`), fingerprint
  `motorola/fogos_gn/fogos:14/U1UGS34.23-82-4-6/e2de7a-25076f:user/release-keys`
- Build: `TARGET=5.4.274-moto-00501 bash ../apatch/build.sh`
  (legacy alias `TARGET=5.4.274`)
- Local build output (`bin/` kept empty in repo; CI `.ko` from the Actions artifact): `bin/moto-g34-5.4.274-moto-00501-kernelpatch.ko`,
  vermagic `5.4.274-moto-00501-g81277149b75b SMP preempt mod_unload
  modversions aarch64`, SHA256
  `a1b5042cf6d4be915536df702f8a4d47faae93cc4b2e7017a9c2901dcf25e4e3`

## Evidence status

- Factory-module `__versions` union (65 stock modules, 1702 symbols):
  47/47 covered CRCs match; `module_layout` = `0xfe3c41cc` confirmed
  on-device. The `0x1e5b7ab7` value seen earlier is the GKI modules'
  `module_layout` under `/vendor/lib/modules/5.4-gki/` and does not
  apply to the vendor kernel.
- Device `boot.img` kernel `__kcrctab` (13360 CRCs): **62/62 match**.
- Real-device loading of `kernelpatch.ko`: still to be confirmed.
