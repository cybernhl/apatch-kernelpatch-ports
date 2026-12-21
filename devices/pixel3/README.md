# Google Pixel 3 (blueline / crosshatch) device evidence

- **Device**: Google Pixel 3 / Pixel 3 XL (`blueline` / `crosshatch` / `b1c1`)
- **SoC**: Qualcomm Snapdragon 845 (`sdm845`)
- **Kernel**: `4.9.185-g15c0389f9d0d-ab6076840` (Android 10 build
  `QQ1A.200205.002`)
- **Vermagic**: see `vermagic.txt`
  (`4.9.185-g15c0389f9d0d-ab6076840 SMP preempt mod_unload modversions aarch64`)

## Files

- `b1c1_defconfig` — official defconfig from the AOSP kernel/msm tree
  (`android-msm-crosshatch-4.9-android11`); this is what the build uses.
- `pixel3-4.9.185-config` — identical copy of `b1c1_defconfig` kept
  under a versioned name (the two files are byte-for-byte the same).
- `pixel3-4.9.185-ikconfig` — complete expanded `.config` (5,241
  lines) extracted from the IKCONFIG embedded in the official
  `QQ1A.200205.002` factory-image kernel, i.e. the exact config the
  shipped kernel was built with.
- `vermagic.txt` — full module vermagic string.
- `pixel3-4.9.185-Module.symvers` — complete symbol CRC table
  (10,870 entries: 6,492 `EXPORT_SYMBOL` + 4,378
  `EXPORT_SYMBOL_GPL`) parsed from the `__kcrctab` of the official
  `QQ1A.200205.002` factory kernel. On 4.9 the CRC values live in
  relocation addends; anchors verified: `module_layout 0xc17c1c8f`,
  `snprintf 0x28318305`, `memset 0xdcb764ad`, `printk 0x985558a1`.
  Format: `0x<crc>\t<symbol>\tvmlinux\t<EXPORT_SYMBOL|EXPORT_SYMBOL_GPL>\t`
  (4.9 has no symbol-namespace field, so the last column is empty).
