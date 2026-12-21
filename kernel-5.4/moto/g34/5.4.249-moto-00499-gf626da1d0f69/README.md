# Moto G34 — 5.4.249-moto-00499-gf626da1d0f69

New G34 variant added 2026-12-21 from a device `boot.img` supplied by
Sit. Shared build script, patches and full evidence record:
[`../README.md`](../README.md) and
[`../apatch/patches/README.md`](../apatch/patches/README.md).

- Device: Moto G34 5G (`fogos`), kernel
  `5.4.249-moto-00499-gf626da1d0f69`, clang r383902b1,
  `#1 SMP PREEMPT Tue Jan 30 12:53:21 CST 2024`
- Build: `TARGET=5.4.249-moto-00499 bash ../apatch/build.sh`
- Vermagic: `5.4.249-moto-00499-gf626da1d0f69 SMP preempt mod_unload
  modversions aarch64`

## Evidence status

- Direct device evidence: IKCONFIG (6,655 lines) and full
  `__kcrctab` Module.symvers (13,347 entries, module_layout
  `0xfe3c41cc`) extracted from the supplied boot.img kernel; see
  `devices/moto-g34/fogos-5.4.249-moto-00499-gf626da1d0f69-config` and
  `devices/moto-g34/moto-g34-5.4.249-moto-00499-Module.symvers`.
- Config is byte-identical to the 00509 IKCONFIG apart from the
  version header. The 62 CRCs used by the existing Moto builds match
  this kernel 62/62.
- Local trial build (2026-12-21, patches 0001–0005, device IKCONFIG,
  boot symvers via modpost): `__versions` 66/66 match against the
  boot table, CFI markers complete. CI builds against the closest
  published same-SUBLEVEL tree
  (`android-14-release-u1ug34.23-28-2`, `8025c1ef`).
- Real-device loading is still unverified.
