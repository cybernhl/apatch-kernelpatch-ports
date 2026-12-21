# POCO X5 5G (moonstone) device evidence

- `vermagic.txt` — full module vermagic for kernel
  `5.4.191-qgki-gfb167cf72fb4` (SM6375/holi, Android Security Patch
  2026-10-01).
- `xiaomi-moonstone-5.4.191-qgki-config` — **not a device dump.**
  Effective post-`olddefconfig` config of the substitute build:
  `gki_defconfig` + `vendor/holi_GKI.config` +
  `vendor/holi_QGKI.config` + `vendor/moonstone_GKI.config` +
  `vendor/moonstone_QGKI.config` from MiCode `moonstone-s-oss`
  `8822527d` (5.4.191), `LOCALVERSION` overridden. The device commit
  `fb167cf72fb4` is not in the MiCode repo and no `/proc/config.gz`
  dump exists yet; replace this file with the real dump when
  available.
- `xiaomi-moonstone-5.4.191-qgki-Module.symvers` — reconstructed from
  genksyms CRCs of the substitute tree/config (12,540 symbols,
  `module_layout 0x9e5a19ee`). **Unproven against the real device
  kernel** until checked against stock modules or a `boot.img`
  `__kcrctab`, or the module loads.

See [`kernel-5.4/xiaomi/moonstone/`](../../kernel-5.4/xiaomi/moonstone/5.4.191-qgki-gfb167cf72fb4/README.md)
for the full target record.
