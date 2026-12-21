# Motorola Moto G34 5G (fogos) device evidence

- **Device**: Moto G34 5G (`fogos`, SM6375 / holi platform)
- **Kernel variants** (see `vermagic.txt` for the full module vermagic
  of each; the two 5.4.254 builds differ in kernelrelease/vermagic and
  their `.ko` files are not interchangeable):
  - `5.4.274-moto-00501-g81277149b75b`
  - `5.4.254-moto-00509-g37ced30109f0`
  - `5.4.254-moto-00513-g0ce9abe20871`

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
  5.4.254-moto-00513 `boot.img` kernel. There is no direct symvers
  for the 00509 build; its CRCs are inferred identical from this
  same-series table (the KernelPatch `.ko` CRCs match 62/62).

Format: `0x<crc>\t<symbol>\tvmlinux\t<EXPORT_SYMBOL|EXPORT_SYMBOL_GPL>\t<namespace>`.
