# `apatch-kernelpatch-ports` (KernelPatch Multi-Kernel LKM Compatibility Matrix)

> Multi-kernel porting & compatibility matrix for APatch KernelPatch (kernelpatch.ko) on non-GKI Linux 4.9 & 5.4 vendor kernels (Qualcomm MSM, Pixel 3, OPPO A5, Redmi 12C, Moto G34).

## Overview & Purpose
This repository serves as a dedicated multi-target compatibility and patch management matrix for APatch's **KernelPatch (`kernelpatch.ko`)** across legacy and vendor-specific non-GKI Linux kernels.

### Supported & Target Kernel Generations:
1. **Kernel 4.9 Series (`kernel-4.9/`)**:
   - `oppo-a5-4.9.82`: OPPO A5 (`SDM450` / `msm-4.9.82` with anti-tamper disarming LKM layers).
     - **Reference Source**: [CVE-2026-43499-OPPO-A5-PBBT30 (by WJNKAC)](https://github.com/WJNKAC/CVE-2026-43499-OPPO-A5-PBBT30/tree/main/src/apatch)
   - `pixel3-4.9.185`: Google Pixel 3 (`blueline` / `SDM845` / `android-msm-crosshatch-4.9-android10`).
2. **Kernel 5.4 Series (`kernel-5.4/`)**:
   - Multi-target configurations for Qualcomm 5.4 QGKI / MSM kernels (Motorola Moto G34 `5.4.274`, Xiaomi Redmi 12C `5.4.233`, and Sony Xperia `5.4.210` / `5.4.295`).

## Directory Structure
```text
apatch-kernelpatch-ports/
├── README.md                          # Architecture & matrix overview
├── kernel-4.9/                        # Linux Kernel 4.9 compatibility targets
│   ├── oppo-a5-4.9.82/                # OPPO A5 (msm-4.9.82) patches & standalone builds
│   └── pixel3-4.9.185/                # Google Pixel 3 (msm-4.9.185) patches & builds
└── kernel-5.4/                        # Linux Kernel 5.4 compatibility targets
    ├── moto-g34-5.4.274/              # Motorola Moto G34 5G (5.4.274)
    ├── redmi-12c-5.4.233/             # Xiaomi Redmi 12C (5.4.233)
    └── xperia-5.4.295/                # Sony Xperia 5.4 series
```

## References & Acknowledgments
- [WJNKAC / CVE-2026-43499-OPPO-A5-PBBT30](https://github.com/WJNKAC/CVE-2026-43499-OPPO-A5-PBBT30)
- [bmax121 / KernelPatch](https://github.com/bmax121/KernelPatch)
- [Haoyu-UT / sesame-root](https://github.com/Haoyu-UT/sesame-root)
