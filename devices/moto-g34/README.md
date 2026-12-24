# Motorola Moto G34 5G (fogos) device evidence

- **Device**: Moto G34 5G (`fogos`, SM6375 / holi platform)
- **Kernel variants** (see `vermagic.txt` for the full module vermagic
  of each; the two 5.4.254 builds differ in kernelrelease/vermagic and
  their `.ko` files are not interchangeable):
  - `5.4.274-moto-00501-g81277149b75b`
  - `5.4.254-moto-00509-g37ced30109f0`
  - `5.4.254-moto-00513-g0ce9abe20871`
  - `5.4.249-moto-00499-gf626da1d0f69`
  - `5.4.295-moto-17303-g0a798237fb53` (Android 15)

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
- `moto-g34-5.4.295-moto-17303-Module.symvers` — complete CRC
  table (13,384 entries: 7,281 `EXPORT_SYMBOL` + 6,103
  `EXPORT_SYMBOL_GPL`, 5-column with namespaces) parsed from the
  `__kcrctab` of the real 17303 `boot.img` kernel supplied
  2026-12-24 (boot.img SHA256
  `324e3b59e6b9887bc71a5ed9561d2f351b2c9744855c2c50bb0d4acd7212b8dc`;
  kernelrelease `5.4.295-moto-17303-g0a798237fb53`, IKCONFIG
  byte-identical to the device config dump above). This replaces
  the earlier reconstructed 13,168-entry genksyms table: all
  13,165 common CRCs agree (0 diffs), the true table adds 219
  entries and drops 3 compiler helpers (`__ashlti3`/`__ashrti3`/
  `__lshrti3`). The KernelPatch build's 66 `__versions` match this
  table **66/66** (direct proof, replacing the earlier inference),
  `module_layout 0xfe3c41cc`.

Format: `0x<crc>\t<symbol>\tvmlinux\t<EXPORT_SYMBOL|EXPORT_SYMBOL_GPL>\t<namespace>`.
