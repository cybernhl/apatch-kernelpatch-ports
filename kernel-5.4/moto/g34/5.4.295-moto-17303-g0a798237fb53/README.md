# Moto G34 — 5.4.295-moto-17303-g0a798237fb53

G34 variant for the Android 15 build `V1UGS35H.75-14-3-12`
(fingerprint
`motorola/fogos_gn/fogos:15/V1UGS35H.75-14-3-12/480680-c914e9:user/release-keys`,
security patch 2026-11-01), known from a collector-app device-info
zip supplied 2026-12-23 (completeness=basic: no stock `.ko`
contents — 271 modules listed under
`/vendor/lib/modules/5.4-gki/` but SELinux-denied in app mode; that
batch is GKI-config and its CRCs must not be applied here). Shared
build script, patches and full evidence record:
[`../README.md`](../README.md) and
[`../apatch/patches/README.md`](../apatch/patches/README.md).

- Build: `TARGET=5.4.295-moto-17303 bash ../apatch/build.sh`
- Local build output (`bin/` kept empty in repo; CI `.ko` from the
  Actions artifact): `bin/moto-g34-5.4.295-moto-17303-kernelpatch.ko`,
  vermagic `5.4.295-moto-17303-g0a798237fb53 SMP preempt mod_unload
  modversions aarch64`, trial build (real device config) 2,456,248 B,
  SHA256
  `4b933b6d7ab88e528cf2ea4e59b8149a284f94fc71540c52b1b76c67c51c1ab2`
- Tree: published `MotorolaMobilityLLC/kernel-msm` branch
  `android-15-release-v1ugs35h.75-14-3-12` head
  `36e466ff088754716cb9eb91d7a79a24a61f5284` (Makefile SUBLEVEL=295),
  the branch matching the fingerprint build — closer than the
  same-SUBLEVEL substitutes the other variants use, but still not
  proven to be the exact device commit `g0a798237fb53`.
- Config: real device `/proc/config.gz` dump supplied 2026-12-23
  via adb staging
  (`devices/moto-g34/fogos-5.4.295-moto-17303-g0a798237fb53-config`,
  6,661 lines; `CONFIG_CC_VERSION_TEXT` confirms clang r383902b1,
  CFI/LTO/SCS/MODVERSIONS/KPROBES/PREEMPT/MODULE_UNLOAD all `y`,
  `CONFIG_MODULE_SIG` not set). It differs from the 274 dump in
  only 23 lines (a few net/serial/USB drivers); rebuilding with it
  instead of the initially borrowed 274 config changed no CRC —
  symvers grew 13,156 → 13,168 entries (+12 driver exports),
  `module_layout` and all 66 `__versions` identical.
  `LOCALVERSION` overridden so kernelrelease/vermagic match the
  device character-for-character.

## Evidence status

- **CRCs unproven against the real 17303 kernel.** No boot.img or
  readable stock vendor modules were supplied (stock `.ko` reads
  are SELinux-denied on Android 15, same as 274), so there is no
  device CRC table to compare against. The reconstructed
  `Module.symvers` (13,168 entries, 5-column, genksyms from the
  substitute tree + real device config) is archived at
  `devices/moto-g34/moto-g34-5.4.295-moto-17303-Module.symvers`,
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
