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

- **CRCs proven against the real 17303 kernel (2026-12-24).** A
  real 17303 `boot.img` was supplied (SHA256
  `324e3b59e6b9887bc71a5ed9561d2f351b2c9744855c2c50bb0d4acd7212b8dc`,
  header v3, kernel 42,144,256 B). Its kernel version string is
  exactly `5.4.295-moto-17303-g0a798237fb53` (clang r383902b1,
  `#1 SMP PREEMPT`), vermagic string in-kernel
  `5.4.295-moto-17303-g0a798237fb53 SMP preempt mod_unload
  modversions aarch64`, and its IKCONFIG is byte-identical to the
  device config dump above (6,661 lines, SHA256
  `3507aa2a8f57fe6cdae710fde17c9383fc8c56451602e74cfb175de5de88e600`).
- The complete `__kcrctab` parsed from that kernel (13,384
  entries: 7,281 `EXPORT_SYMBOL` + 6,103 `EXPORT_SYMBOL_GPL`,
  namespaces `USB_STORAGE` 25 + `VFS_internal_...` 15, 5-column,
  SHA256
  `5a9de0e9ffd3f75a86c0f77b4edd9d61230313f42c612f750f48e7580a474022`)
  is archived at
  `devices/moto-g34/moto-g34-5.4.295-moto-17303-Module.symvers`,
  replacing the earlier reconstructed 13,168-entry genksyms
  table (all 13,165 common CRCs agree, 0 diffs; true table adds
  219 entries, drops `__ashlti3`/`__ashrti3`/`__lshrti3`).
- The trial build's 66 `__versions` entries match that true table
  **66/66, 0 mismatches, 0 missing** — direct proof, replacing
  the earlier inference from the proven 00501 set.
  `module_layout 0xfe3c41cc`, same as every other G34 variant.
- CFI: `__cfi_check` defined, `__cfi_slowpath` imported, 38
  `*.cfi_jt` symbols, `this_module` 896 B, import_ns
  `VFS_internal_...` + `ANDROID_GKI_VFS_EXPORT_ONLY`, 65 undefined
  symbols all present in the true symvers.
- Real-device loading on a 17303 unit: still to be confirmed. Note
  this `.ko` is not interchangeable with the other G34 variants
  despite identical CRCs — vermagic differs.
