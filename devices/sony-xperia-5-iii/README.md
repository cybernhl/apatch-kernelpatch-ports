# Sony Xperia 5 III (SOG05) device evidence

- `vermagic.txt` — full module vermagic for kernel
  `5.4.210-qgki-g55a0c74ba38a` (pdx214, SM8350/lahaina, Android 13).
- `sony-xperia-5-iii-5.4.210-qgki-config` — **not a device dump.**
  Effective post-`olddefconfig` config of the substitute build:
  `gki_defconfig` + `vendor/lahaina_GKI.config` +
  `vendor/lahaina_QGKI.config` from Sony official
  `sonyxperiadev/kernel` `775d4ad9` (`aosp/LA.UM.9.16.r1`, exactly
  5.4.210), `LOCALVERSION` overridden, `UAPI_HEADER_TEST` disabled
  (host hdrtest only). Stock commit `55a0c74ba38a` is not published
  and no `/proc/config.gz` dump exists yet; replace this file with
  the real dump when available.
- `sony-xperia-5-iii-5.4.210-qgki-Module.symvers` — reconstructed
  from genksyms CRCs of the substitute tree/config (12,180 symbols,
  `module_layout 0x7f3c5d5e`). **Unproven against the real Sony
  kernel** until checked against stock modules or a `boot.img`
  `__kcrctab`, or the module loads.

See
[`kernel-5.4/sony/xperia-5-iii/`](../../kernel-5.4/sony/xperia-5-iii/5.4.210-qgki-g55a0c74ba38a/README.md)
for the full target record.
