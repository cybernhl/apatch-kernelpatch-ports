# Moto G34 — 5.4.295-moto-17303-g0a798237fb53

G34 variant for the Android 15 build `V1UGS35H.75-14-3-12`
(fingerprint
`motorola/fogos_gn/fogos:15/V1UGS35H.75-14-3-12/480680-c914e9:user/release-keys`,
security patch 2026-11-01), known from a collector-app device-info
zip supplied 2026-12-23 (completeness=basic: no `/proc/config.gz`,
no stock `.ko` contents — 271 modules listed under
`/vendor/lib/modules/5.4-gki/` but SELinux-denied in app mode; that
batch is GKI-config and its CRCs must not be applied here). Shared
build script, patches and full evidence record:
[`../README.md`](../README.md) and
[`../apatch/patches/README.md`](../apatch/patches/README.md).

- Build: `TARGET=5.4.295-moto-17303 bash ../apatch/build.sh`
- Local build output (`bin/` kept empty in repo; CI `.ko` from the
  Actions artifact): `bin/moto-g34-5.4.295-moto-17303-kernelpatch.ko`,
  vermagic `5.4.295-moto-17303-g0a798237fb53 SMP preempt mod_unload
  modversions aarch64`, trial build 2,456,248 B, SHA256
  `8267d43bf5b1ae2d82011d6d0ce6eb44fc966a14c667ab4f49b8abb10a8782d8`
- Tree: published `MotorolaMobilityLLC/kernel-msm` branch
  `android-15-release-v1ugs35h.75-14-3-12` head
  `36e466ff088754716cb9eb91d7a79a24a61f5284` (Makefile SUBLEVEL=295),
  the branch matching the fingerprint build — closer than the
  same-SUBLEVEL substitutes the other variants use, but still not
  proven to be the exact device commit `g0a798237fb53`.
- Config: borrowed 5.4.274 device dump
  (`devices/moto-g34/fogos-5.4.274-config`, assumption — no 17303
  config dump exists yet), clang r383902b1 assumed same as the other
  variants. `LOCALVERSION` overridden so kernelrelease/vermagic
  match the device character-for-character.

## Evidence status

- **CRCs unproven against the real 17303 kernel.** No boot.img,
  config dump or readable stock vendor modules were supplied, so
  there is no device CRC table to compare against. The reconstructed
  `Module.symvers` (13,156 entries, 5-column, genksyms from the
  substitute tree + borrowed config) is archived at
  `devices/moto-g34/moto-g34-5.4.295-moto-17303-Module.symvers`
  (SHA256
  `a616beece1035515080ed86b9946f0195469791bcdc98cd2f22940f1c72ca377`),
  labelled reconstructed, not device-extracted.
- Inference only: the trial build's 66 `__versions` entries are
  **identical to the 00501 build's**, which are proven 62/62 against
  the 00501 device `boot.img` kernel (plus the 0004/0005 additions
  proven on 00499/sunstone), and `module_layout` is the same
  `0xfe3c41cc` as every other G34 variant. That makes CRC agreement
  on 17303 likely, not proven — a `boot.img` or readable stock
  vendor modules from this build would settle it.
- CFI: `__cfi_check` defined, `__cfi_slowpath` imported, 38
  `*.cfi_jt` symbols, `this_module` 896 B, import_ns
  `VFS_internal_...` + `ANDROID_GKI_VFS_EXPORT_ONLY`, 65 undefined
  symbols all present in the reconstructed symvers.
- Real-device loading on a 17303 unit: still to be confirmed. Note
  this `.ko` is not interchangeable with the other G34 variants
  despite identical CRCs — vermagic differs.
