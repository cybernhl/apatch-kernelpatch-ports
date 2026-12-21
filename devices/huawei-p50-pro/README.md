# HUAWEI P50 Pro (JAD-AL80) device evidence

- `vermagic.txt` — full module vermagic for kernel
  `5.4.86-qgki-g25655b54fb05-dirty` (HarmonyOS 4.2.0.211
  (C00E182R5P7), Android 12 / API 31, SM8350/lahaina).
- `huawei-p50-pro-5.4.86-qgki-config` — **not a device dump.** Effective
  post-`olddefconfig` config of the substitute build:
  `gki_defconfig` + `vendor/lahaina_GKI.config` +
  `vendor/lahaina_QGKI.config` from OnePlusOSS
  android_kernel_oneplus_sm8350 `d0af825c`, `LOCALVERSION` overridden
  to `-qgki-g25655b54fb05-dirty`, plus the documented build fixups
  (`UAPI_HEADER_TEST`, `OPLUS_SM8350_CHARGER` and
  `OPLUS_FEATURE_SLABTRACE_DEBUG` disabled; see the target README).
  No official HUAWEI kernel source for this device/build was found and
  no `/proc/config.gz` dump exists yet; replace this file with the
  real dump when available.
- `huawei-p50-pro-5.4.86-qgki-Module.symvers` — reconstructed from
  genksyms CRCs of the substitute tree/config (12,598 symbols,
  `module_layout 0x9b28d0d7`). **Unproven against the real HUAWEI
  kernel** until checked against stock modules or a `boot.img`
  `__kcrctab`, or the module loads.

See [`kernel-5.4/huawei/p50-pro/`](../../kernel-5.4/huawei/p50-pro/5.4.86-qgki-g25655b54fb05-dirty/README.md)
for the full target record.
