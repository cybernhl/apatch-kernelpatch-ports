# HONOR X9a 5G (RMO-NX1) device evidence

- `vermagic.txt` — full module vermagic for kernel
  `5.4.274-qgki-g6bced53b6b8b` (MagicOS 7.1.0.337(C185E7R2P4),
  Android 13, SM6375/holi).
- `honor-x9a-5.4.274-qgki-config` — **not a device dump.** Effective
  post-`olddefconfig` config of the substitute build:
  `gki_defconfig` + `vendor/holi_GKI.config` + `vendor/holi_QGKI.config`
  from Motorola kernel-msm `e76be71a`, `LOCALVERSION` overridden.
  HONOR publishes no kernel source for this device and no
  `/proc/config.gz` dump exists yet; replace this file with the real
  dump when available.
- `honor-x9a-5.4.274-qgki-Module.symvers` — reconstructed from
  genksyms CRCs of the substitute tree/config (12,356 symbols).
  **Unproven against the real HONOR kernel** until checked against
  stock modules or a `boot.img` `__kcrctab`, or the module loads.

See [`kernel-5.4/honor/x9a/`](../../kernel-5.4/honor/x9a/5.4.274-qgki-g6bced53b6b8b/README.md)
for the full target record.
