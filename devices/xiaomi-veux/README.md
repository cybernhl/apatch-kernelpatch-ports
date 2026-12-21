# Xiaomi veux device evidence

- `vermagic.txt` — full module vermagic for kernel
  `5.4.274-qgki-g82179e362f33` (Redmi Note 11 Pro 5G /
  POCO X4 Pro 5G, SM6375/holi).
- `xiaomi-veux-5.4.274-qgki-config` — **not a device dump, and not
  device-derived.** Effective post-`olddefconfig` config of the
  substitute build: `gki_defconfig` + `vendor/holi_GKI.config` +
  `vendor/holi_QGKI.config` from Motorola kernel-msm `e76be71a`,
  `LOCALVERSION` overridden. The config is inferred from the
  `-qgki` release string: Xiaomi's official MiCode source is only
  the `veux-r-oss` branch (head
  `61397e524093d1ccb94769b5460825e2eaf8871e`, Makefile 5.4.134, not
  the device kernel), the device commit `82179e362f33` is not
  published, and no `/proc/config.gz` dump exists yet; replace this
  file with the real dump when available.
- `xiaomi-veux-5.4.274-qgki-Module.symvers` — reconstructed from
  genksyms CRCs of the substitute tree/config (12,356 symbols).
  **Unproven against the real veux kernel** until checked against
  stock modules or a `boot.img` `__kcrctab`, or the module loads.

See [`kernel-5.4/xiaomi/veux/`](../../kernel-5.4/xiaomi/veux/5.4.274-qgki-g82179e362f33/README.md)
for the full target record.
