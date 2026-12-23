# Motorola Moto G34 5G (fogos) device evidence

- **Device**: Moto G34 5G (`fogos`, SM6375 / holi platform)
- **Kernel variants** (see `vermagic.txt` for the full module vermagic
  of each; the two 5.4.254 builds differ in kernelrelease/vermagic and
  their `.ko` files are not interchangeable):
  - `5.4.274-moto-00501-g81277149b75b`
  - `5.4.254-moto-00509-g37ced30109f0`
  - `5.4.254-moto-00513-g0ce9abe20871`
  - `5.4.249-moto-00499-gf626da1d0f69`
  - `5.4.295-moto-17303-g0a798237fb53` (Android 15, CRCs unproven)

## Files

- `fogos-5.4.274-config` — full kernel `.config` dumped from the
  5.4.274 device. The 5.4.254 variants have no config dump of their
  own and borrow this config (assumption, cross-checked against the
  254 config fragments; see `kernel-5.4/moto/g34/README.md`).
- `vermagic.txt` — full vermagic string per variant.
- `moto-g34-5.4.274-moto-00501-Module.symvers` — complete symbol CRC
  table (13,360 entries) parsed from the `__kcrctab` of the real
  5.4.274 device `boot.img` kernel.
- `moto-g34-5.4.254-moto-00513-Module.symvers` — complete symbol CRC
  table (13,350 entries) parsed from the `__kcrctab` of the
  5.4.254-moto-00513 `boot.img` kernel.
- `fogos-5.4.254-moto-00509-g37ced30109f0-config` /
  `moto-g34-5.4.254-moto-00509-Module.symvers` — IKCONFIG (6,655
  lines) and complete CRC table (13,350 entries) from the 00509
  `boot.img` supplied 2026-12-21; the KernelPatch `.ko` CRCs match
  this table 62/62 (direct proof, replacing the earlier inference).
- `fogos-5.4.249-moto-00499-gf626da1d0f69-config` /
  `moto-g34-5.4.249-moto-00499-Module.symvers` — IKCONFIG (6,655
  lines) and complete CRC table (13,347 entries) from the 00499
  `boot.img` supplied 2026-12-21 (new variant).
- `fogos-5.4.295-moto-17303-g0a798237fb53-config` — real device
  `/proc/config.gz` dump (6,661 lines, adb staging 2026-12-23;
  clang r383902b1 confirmed, differs from the 274 dump in 23 lines).
- `moto-g34-5.4.295-moto-17303-Module.symvers` — **reconstructed**
  CRC table (13,168 entries, genksyms from the published
  `android-15-release-v1ugs35h.75-14-3-12` tree head `36e466ff…`
  with the real device config above), **not** device-extracted:
  no readable stock modules exist for this Android 15 variant
  (SELinux-denied), so 17303 CRCs are unproven (the build's 66
  `__versions` happen to be identical to the proven 00501 set,
  `module_layout 0xfe3c41cc` — inference only). Export type column
  is `EXPORT_SYMBOL_GPL` throughout (the reconstruction does not
  preserve the ordinary/GPL distinction).

Format: `0x<crc>\t<symbol>\tvmlinux\t<EXPORT_SYMBOL|EXPORT_SYMBOL_GPL>\t<namespace>`.
