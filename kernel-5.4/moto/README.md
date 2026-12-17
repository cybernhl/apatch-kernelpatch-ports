# Moto — KernelPatch LKM ports (kernel 5.4)

Motorola device ports of APatch KernelPatch (`kernelpatch.ko`) for
non-GKI vendor kernel 5.4, organised by model, then by exact
kernelrelease variant. Each variant directory holds its own prebuilt
`.ko` (named with the moto build number so variants cannot be mixed
up) and a README stating its evidence status; the shared build script
and patch set live with the model.

```text
moto/
├── g34/    # Moto G34 5G (fogos, SM6375/holi) — see g34/README.md
│   ├── 5.4.274-moto-00501-g81277149b75b/
│   ├── 5.4.254-moto-00509-g37ced30109f0/
│   ├── 5.4.254-moto-00513-g0ce9abe20871/
│   └── apatch/          # shared build.sh + patches for all G34 variants
└── g55/    # Moto G55 — reserved, no device evidence yet
```
