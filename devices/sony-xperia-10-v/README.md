# Sony Xperia 10 V (SO-52D) device evidence

- `vermagic.txt` — full module vermagic for kernel
  `5.4.295-qgki-g1da550e1d37c` (pdx235, SM6375/holi).
- `sony-xperia-10-v-5.4.295-qgki-config` — **not a device dump.**
  Effective post-`olddefconfig` config of the substitute build:
  `gki_defconfig` + `vendor/holi_GKI.config` +
  `vendor/holi_QGKI.config` from
  `LineageOS/android_kernel_sony_sm6375` `2b9e22c7` (exactly
  5.4.295, qcom/lineage-20 side branch), `LOCALVERSION` overridden.
  Stock commit `1da550e1d37c` is not published and no
  `/proc/config.gz` dump exists yet; replace this file with the
  real dump when available.
- `sony-xperia-10-v-5.4.295-qgki-Module.symvers` — reconstructed
  from genksyms CRCs of the substitute tree/config (12,466 symbols,
  `module_layout 0x44da611c`). **Unproven against the real Sony
  kernel** until checked against stock modules or a `boot.img`
  `__kcrctab`, or the module loads.

See
[`kernel-5.4/sony/xperia-10-v/`](../../kernel-5.4/sony/xperia-10-v/5.4.295-qgki-g1da550e1d37c/README.md)
for the full target record.
