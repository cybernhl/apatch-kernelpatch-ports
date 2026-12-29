# `apatch-kernelpatch-ports` (KernelPatch Multi-Kernel LKM Compatibility Matrix)

> Multi-kernel porting & compatibility matrix for APatch KernelPatch
> (`kernelpatch.ko`) on non-GKI Linux 4.9 & 5.4 vendor kernels, plus one
> self-built Android 5.4 GKI target (android12-5.4).
> Upstream KernelPatch is pinned at `d4c88d6`
> ([bmax121/KernelPatch](https://github.com/bmax121/KernelPatch),
> `0.13.9-19-gd4c88d6`) for every target below; upstream code is not
> edited, all adaptation lives in per-target numbered patches.

## Target matrix

| Device | kernelrelease | Directory | CI job | Symbol-CRC evidence | Real-device loading |
|---|---|---|---|---|---|
| OPPO A5 (SDM450) | `msm-4.9.82` | [`kernel-4.9/oppo-a5-4.9.82/`](kernel-4.9/oppo-a5-4.9.82/README.md) | `build-oppo-a5` | Reference port; execve argv semantics (fix22) verified on-device 2026-11-07, see patches README | **Verified** (reference target) |
| Google Pixel 3 (`blueline`, SDM845) | `4.9.185-g15c0389f9d0d-ab6076840` | [`kernel-4.9/pixel3-4.9.185/`](kernel-4.9/pixel3-4.9.185/README.md) | `build-pixel3` | Official `QQ1A.200205.002` factory kernel `__kcrctab`: **57/57 match**, `module_layout 0xc17c1c8f` | Pending |
| Moto G34 5G (`fogos`, SM6375/holi) | `5.4.274-moto-00501-g81277149b75b` | [`kernel-5.4/moto/g34/5.4.274-moto-00501-g81277149b75b/`](kernel-5.4/moto/g34/5.4.274-moto-00501-g81277149b75b/README.md) | `build-moto-g34` (matrix `5.4.274-moto-00501`) | Device `boot.img` kernel `__kcrctab`: **62/62 match**, `module_layout 0xfe3c41cc` | Pending |
| Moto G34 5G (`fogos`) | `5.4.254-moto-00513-g0ce9abe20871` | [`kernel-5.4/moto/g34/5.4.254-moto-00513-g0ce9abe20871/`](kernel-5.4/moto/g34/5.4.254-moto-00513-g0ce9abe20871/README.md) | `build-moto-g34` (matrix `5.4.254-moto-00513`) | `boot.img` kernel `__kcrctab`: **62/62 match**, `module_layout 0xfe3c41cc` | Pending |
| Moto G34 5G (`fogos`) | `5.4.254-moto-00509-g37ced30109f0` | [`kernel-5.4/moto/g34/5.4.254-moto-00509-g37ced30109f0/`](kernel-5.4/moto/g34/5.4.254-moto-00509-g37ced30109f0/README.md) | `build-moto-g34` (matrix `5.4.254-moto-00509`) | Device `boot.img` kernel `__kcrctab`: **62/62 match** (direct proof since 2026-12-21; previously inferred from 00513), `module_layout 0xfe3c41cc` | Pending |
| Moto G34 5G (`fogos`) | `5.4.249-moto-00499-gf626da1d0f69` | [`kernel-5.4/moto/g34/5.4.249-moto-00499-gf626da1d0f69/`](kernel-5.4/moto/g34/5.4.249-moto-00499-gf626da1d0f69/README.md) | `build-moto-g34` (matrix `5.4.249-moto-00499`) | Device `boot.img` IKCONFIG + `__kcrctab` (13,347 CRCs); trial build `__versions` 66/66 match, `module_layout 0xfe3c41cc` | Pending |
| Moto G34 5G (`fogos`, Android 15) | `5.4.295-moto-17303-g0a798237fb53` | [`kernel-5.4/moto/g34/5.4.295-moto-17303-g0a798237fb53/`](kernel-5.4/moto/g34/5.4.295-moto-17303-g0a798237fb53/README.md) | `build-moto-g34` (matrix `5.4.295-moto-17303`) | Device `boot.img` IKCONFIG + `__kcrctab` (13,384 CRCs, supplied 2026-12-24); `__versions` **66/66 match** (direct proof, replacing earlier inference), `module_layout 0xfe3c41cc`; published `android-15-release-v1ugs35h.75-14-3-12` tree + real device config dump | Pending |
| HONOR X9a 5G (`RMO-NX1`, SM6375/holi) | `5.4.274-qgki-g6bced53b6b8b` | [`kernel-5.4/honor/x9a/5.4.274-qgki-g6bced53b6b8b/`](kernel-5.4/honor/x9a/5.4.274-qgki-g6bced53b6b8b/README.md) | `build-honor-x9a` | HONOR source unpublished; substitute holi tree + real device config dump (2026-12-21); **stock 337 `vmlinux.elf` `__kcrctab` extracted (13,978 CRCs, `module_layout 0xb65e8913`), static blind check 65/65 match**; `MODULE_SIG_FORCE=y` still rejects unsigned modules | Pending (signature blocked) |
| Sony Xperia 5 III (`SOG05`, pdx214, SM8350/lahaina) | `5.4.210-qgki-g55a0c74ba38a` | [`kernel-5.4/sony/xperia-5-iii/5.4.210-qgki-g55a0c74ba38a/`](kernel-5.4/sony/xperia-5-iii/5.4.210-qgki-g55a0c74ba38a/README.md) | `build-sony` (matrix `xperia-5-iii`) | **Unproven**: stock commit unpublished, no device config dump; Sony official 5.4.210 lahaina tree + QGKI merge config, `module_layout 0x7f3c5d5e` from genksyms only | Pending |
| Sony Xperia 10 V (`SO-52D`, pdx235, SM6375/holi) | `5.4.295-qgki-g1da550e1d37c` | [`kernel-5.4/sony/xperia-10-v/5.4.295-qgki-g1da550e1d37c/`](kernel-5.4/sony/xperia-10-v/5.4.295-qgki-g1da550e1d37c/README.md) | `build-sony` (matrix `xperia-10-v`) | **Unproven**: stock commit unpublished, no device config dump; LineageOS Sony SM6375 5.4.295 tree + QGKI merge config, `module_layout 0x44da611c` from genksyms only | Pending |
| HUAWEI P50 Pro (`JAD-AL80`, SM8350/lahaina) | `5.4.86-qgki-g25655b54fb05-dirty` | [`kernel-5.4/huawei/p50-pro/5.4.86-qgki-g25655b54fb05-dirty/`](kernel-5.4/huawei/p50-pro/5.4.86-qgki-g25655b54fb05-dirty/README.md) | `build-huawei-p50-pro` | **Unproven**: HUAWEI source unpublished, no device config dump; OnePlusOSS SM8350 5.4.86 lahaina tree + QGKI merge config, `module_layout 0x9b28d0d7` from genksyms only | Pending |
| Redmi Note 11 Pro 5G / POCO X4 Pro 5G (`veux`, SM6375/holi) | `5.4.274-qgki-g82179e362f33` | [`kernel-5.4/xiaomi/veux/5.4.274-qgki-g82179e362f33/`](kernel-5.4/xiaomi/veux/5.4.274-qgki-g82179e362f33/README.md) | `build-xiaomi-veux` | **Unproven**: device commit unpublished, no device config dump; Motorola kernel-msm 5.4.274 holi tree + QGKI merge config, `module_layout 0xfe3c41cc` from genksyms only | Pending |
| POCO X5 5G (`moonstone`, SM6375/holi) | `5.4.191-qgki-gfb167cf72fb4` | [`kernel-5.4/xiaomi/moonstone/5.4.191-qgki-gfb167cf72fb4/`](kernel-5.4/xiaomi/moonstone/5.4.191-qgki-gfb167cf72fb4/README.md) | `build-xiaomi-moonstone` | **Unproven**: device commit unpublished, no device config dump; MiCode `moonstone-s-oss` 5.4.191 tree + QGKI merge config, `module_layout 0x9e5a19ee` from genksyms only | Pending |
| Redmi 22101317C (`sunstone`, holi) | `5.4.233-qgki-gfd9e0cbf9fc3` | [`kernel-5.4/xiaomi/sunstone/5.4.233-qgki-gfd9e0cbf9fc3/`](kernel-5.4/xiaomi/sunstone/5.4.233-qgki-gfd9e0cbf9fc3/README.md) | `build-xiaomi-sunstone` | Official firmware `boot.img` complete `__kcrctab` (13,573 CRCs): `__versions` **66/66 match**, `module_layout 0x9e5a19ee`; substitute `sunstone-u-oss` tree + real device config | Pending |
| Android GKI 5.4 (`android12-5.4`, self-built, not a device) | `5.4.302-android12-9-g250657e3e4fa` | [`kernel-5.4/gki/5.4.302-android12-9/`](kernel-5.4/gki/5.4.302-android12-9/README.md) | `build-gki-5-4` | In-tree `android/abi_gki_aarch64.xml`: `__versions` **54/54 covered match**, symvers 4698/4698, `module_layout 0x2f279e7b`; **12 undefined symbols are non-KMI** (trimmed on real GKI, load would fail) | Pending (expected to fail on trimmed GKI; factory `-ab<buildid>` vermagic will not match) |
| Moto G55 | — | [`kernel-5.4/moto/g55/`](kernel-5.4/moto/g55/README.md) | — | Reserved placeholder; no device evidence yet | — |

Notes on the two 5.4.254 builds: `00509` and `00513` are different
vendor builds of the same 5.4.254 base. Their symbol CRCs are
identical (proven against both `boot.img` kernels since 2026-12-21), but
kernelrelease — and therefore module vermagic — differs, so the two
`.ko` files are **not interchangeable**: each variant's `.ko` is named
with the moto build number so variants cannot be mixed up.

`bin/` in each variant directory is where a **local build** writes its
`.ko` output; it is kept empty in the repo (no `.ko` is committed).
For CI builds, download the `.ko` from the GitHub Actions **artifact**
of the corresponding job (the `.ko` is at the root of the artifact zip,
with `patches/` alongside).

HONOR X9a is planned as two targets: the 7.1.0.227 firmware kernel
`5.4.233-qgki-g6a3d793a5c92` and the 7.1.0.337 device kernel
`5.4.274-qgki-g6bced53b6b8b` (the row above; its CI job
already exists, CRCs still unproven). Device config for the 7.1.0.337 build was
provided 2026-12-21 and is now the build input (CRCs still unproven).
No 5.4.233 build exists yet, but its firmware evidence (IKCONFIG and
the full stock `__kcrctab` CRC table, `module_layout 0xb5db1659`) is
in [`devices/honor-x9a/`](devices/honor-x9a/README.md), so a future
233 build can be CRC-proven; those values must not be applied to the
5.4.274 build.

## Directory structure

```text
.
├── README.md                          # this matrix overview
├── devices/                           # per-device evidence: config, vermagic.txt, Module.symvers
│   ├── oppo-a5/                       # CI config (vanilla-derived), vermagic, symvers
│   ├── pixel3/                        # b1c1_defconfig, factory IKCONFIG, vermagic, symvers
│   ├── moto-g34/                      # fogos config dump, vermagic, symvers x5 variants
│   ├── honor-x9a/                     # 337 device config dump, vermagic, stock __kcrctab symvers
│   ├── sony-xperia-5-iii/             # QGKI substitute config, vermagic, symvers (unproven)
│   ├── sony-xperia-10-v/              # QGKI substitute config, vermagic, symvers (unproven)
│   ├── huawei-p50-pro/                # QGKI substitute config, vermagic, symvers (unproven)
│   ├── xiaomi-veux/                   # QGKI substitute config, vermagic, symvers (unproven)
│   ├── xiaomi-moonstone/              # QGKI substitute config, vermagic, symvers (unproven)
│   ├── xiaomi-sunstone/               # device config dump, vermagic, stock vendor union symvers
│   ├── gki-5.4/                       # GKI gki_defconfig effective config, vermagic, symvers
├── kernel-4.9/
│   ├── oppo-a5-4.9.82/                # reference port (patches + build.sh)
│   └── pixel3-4.9.185/                # Pixel 3 port (bin/ = local build output)
├── kernel-5.4/
│   ├── honor/
│   │   └── x9a/
│   │       ├── 5.4.274-qgki-g6bced53b6b8b/   # variant README (bin/ = local build output)
│   │       └── apatch/                # build.sh + patches
│   ├── sony/
│   │   ├── apatch/                    # shared build.sh + patches (both Sony targets)
│   │   ├── xperia-5-iii/
│   │   │   └── 5.4.210-qgki-g55a0c74ba38a/   # variant README (bin/ = local build output)
│   │   └── xperia-10-v/
│   │       └── 5.4.295-qgki-g1da550e1d37c/   # variant README (bin/ = local build output)
│   ├── huawei/
│   │   └── p50-pro/
│   │       ├── 5.4.86-qgki-g25655b54fb05-dirty/   # variant README (bin/ = local build output)
│   │       └── apatch/                # build.sh + patches
│   ├── xiaomi/
│   │   ├── veux/
│   │   │   ├── 5.4.274-qgki-g82179e362f33/   # variant README (bin/ = local build output)
│   │   │   └── apatch/                # build.sh + patches
│   │   ├── moonstone/
│   │   │   ├── 5.4.191-qgki-gfb167cf72fb4/   # variant README (bin/ = local build output)
│   │   │   └── apatch/                # build.sh + patches
│   │   └── sunstone/
│   │       ├── 5.4.233-qgki-gfd9e0cbf9fc3/   # variant README (bin/ = local build output)
│   │       └── apatch/                # build.sh + patches
│   ├── gki/
│   │   ├── 5.4.302-android12-9/       # variant README (bin/ = local build output)
│   │   └── apatch/                    # build.sh + patches (android12-5.4 GKI)
│   └── moto/
│       ├── README.md                  # Moto index
│       ├── g34/
│       │   ├── README.md              # shared evidence record
│       │   ├── 5.4.274-moto-00501-g81277149b75b/   # variant README (bin/ = local build output)
│       │   ├── 5.4.254-moto-00509-g37ced30109f0/   # variant README (bin/ = local build output)
│       │   ├── 5.4.254-moto-00513-g0ce9abe20871/   # variant README (bin/ = local build output)
│       │   ├── 5.4.249-moto-00499-gf626da1d0f69/   # variant README (bin/ = local build output)
│       │   ├── 5.4.295-moto-17303-g0a798237fb53/   # variant README (bin/ = local build output)
│       │   └── apatch/                # shared build.sh + patches (all G34 variants)
│       └── g55/                       # reserved placeholder
└── tools/
    └── compare_elf.py                 # ELF section / vermagic comparison utility
```

## CI and artifacts

Workflow: [`.github/workflows/build-lkms.yml`](.github/workflows/build-lkms.yml),
triggered on push to `master`, `v*` tags, pull requests to `master`,
and `workflow_dispatch`. Fifteen jobs:

| Job | Artifact |
|---|---|
| `build-oppo-a5` | `kernelpatch-oppo-a5-4.9.82-ko` |
| `build-pixel3` | `kernelpatch-pixel3-4.9.185-ko` |
| `build-moto-g34` × 5 matrix targets | `moto-g34-<target>-kernelpatch-ko` |
| `build-honor-x9a` | `honor-x9a-5.4.274-qgki-kernelpatch-ko` |
| `build-sony` × 2 matrix targets | `sony-<target>-kernelpatch-ko` |
| `build-huawei-p50-pro` | `huawei-p50-pro-5.4.86-qgki-kernelpatch-ko` |
| `build-xiaomi-veux` | `xiaomi-veux-5.4.274-qgki-kernelpatch-ko` |
| `build-xiaomi-moonstone` | `xiaomi-moonstone-5.4.191-qgki-kernelpatch-ko` |
| `build-xiaomi-sunstone` | `xiaomi-sunstone-5.4.233-qgki-kernelpatch-ko` |
| `build-gki-5-4` | `gki-5.4.302-android12-9-kernelpatch-ko` |

Moto, HONOR, Sony, HUAWEI, Xiaomi and GKI artifacts are staged so the `.ko` sits at the zip root with
`patches/` beside it, and the job fails if the `.ko` is missing.
Each target is an independent job: adding a device never modifies a
verified target's job.

## Building locally

Each target has a reproducible `build.sh` that fetches the pinned
kernel source, toolchain and KernelPatch `d4c88d6`, applies the
numbered patches in order (hard failure on conflict), and verifies
`kernelrelease` before building:

```sh
# OPPO A5 — see kernel-4.9/oppo-a5-4.9.82/apatch/patches/README.md
bash kernel-4.9/oppo-a5-4.9.82/apatch/build.sh

# Pixel 3 (official kernel/msm commit + b1c1_defconfig, clang r353983c)
bash kernel-4.9/pixel3-4.9.185/apatch/build.sh /tmp/pixel3-kp49

# Moto G34 (device config dump, clang r383902b1; TARGET selects variant)
bash kernel-5.4/moto/g34/apatch/build.sh                                # 5.4.274-moto-00501
TARGET=5.4.254-moto-00509 bash kernel-5.4/moto/g34/apatch/build.sh
TARGET=5.4.254-moto-00513 bash kernel-5.4/moto/g34/apatch/build.sh
TARGET=5.4.249-moto-00499 bash kernel-5.4/moto/g34/apatch/build.sh
TARGET=5.4.295-moto-17303 bash kernel-5.4/moto/g34/apatch/build.sh

# HONOR X9a (substitute holi tree + 7.1.0.337 device config, clang r383902b1)
bash kernel-5.4/honor/x9a/apatch/build.sh

# Sony Xperia 5 III / 10 V (substitute QGKI trees, clang r383902b1)
TARGET=xperia-5-iii bash kernel-5.4/sony/apatch/build.sh
TARGET=xperia-10-v bash kernel-5.4/sony/apatch/build.sh

# HUAWEI P50 Pro / veux / moonstone / sunstone (substitute trees, clang r383902b1)
bash kernel-5.4/huawei/p50-pro/apatch/build.sh
bash kernel-5.4/xiaomi/veux/apatch/build.sh
bash kernel-5.4/xiaomi/moonstone/apatch/build.sh
bash kernel-5.4/xiaomi/sunstone/apatch/build.sh   # device config + stock CRC overrides

# Android GKI 5.4 (kernel/common android12-5.4, gki_defconfig, clang r416183b)
bash kernel-5.4/gki/apatch/build.sh
```

Because these kernels use `CONFIG_MODVERSIONS=y`, a
`modules_prepare`-only build would leave `__versions` empty. The
build scripts compile the built-in kernel objects (avoiding the
memory-heavy final ThinLTO `vmlinux` link) and reconstruct
`Module.symvers` from the per-object genksyms `.symversions` CRCs, so
the module carries real symbol CRCs. The full `kpm/` object set is
built — nothing is pruned.

Building on macOS needs extra host-tool fixes (Kbuild's `modpost`
and friends assume a Linux host); see
[docs/build-macos.md](docs/build-macos.md) — note it is not yet
verified on a real Mac. Where official firmware packages (the
strongest CRC evidence) are found and how they are verified is
recorded in [docs/firmware-sources.md](docs/firmware-sources.md).

Porting rule learned across targets: a verified port to another
kernel version is a reference approach, not a set of names to match.
4.9 / 5.4 internals differ, so each change is re-derived against the
target tree, and every patch's rationale is documented in the
target's patches README. Forced `-DCONFIG_*` defines from one vendor
tree are audited before carrying over — they can shift
`struct module` layout on a device whose official config never
enabled them.

## How symbol CRCs are proven

CRC agreement is checked against the real device kernel, not assumed
from a substitute source tree:

1. Unpack the device `boot.img`, restore the kernel Image to ELF
   (e.g. with `vmlinux-to-elf`), and parse `__ksymtab` / `__kcrctab`
   across both the `EXPORT_SYMBOL` and `EXPORT_SYMBOL_GPL` tables —
   the complete CRC table, including GPL-only helpers no stock
   module imports. On 4.9 the CRC values live in relocation addends
   and the `__kcrctab` slots read as 0 until boot-time relocation;
   zeros there are a parsing trap, not evidence.
2. Compare every `__versions` entry of the built `.ko` against that
   table and record covered/matching counts in the target README.
   Results so far: Pixel 3 57/57, Moto G34 00501 62/62, Moto G34
   00513 62/62, 00509 62/62 (direct boot.img proof since
   2026-12-21), 00499 trial build 66/66, sunstone 66/66 (official
   firmware boot.img, 2026-12-23). Sunstone is the one target
   where proven stock-module CRCs override genksyms in the
   reconstructed symvers before modpost (its substitute tree is a
   newer vendor drop); the `.ko` binary is never patched after
   building anywhere.
3. Where no `boot.img` is available, the union of `__versions`
   across all stock vendor modules is the fallback; symbols no stock
   module imports stay explicitly uncovered.

> **GKI CRC warning:** a `*-gki` module directory (e.g.
> `/vendor/lib/modules/5.4-gki/` on the Moto G34) holds modules with
> the same vermagic as the vendor modules but built with the GKI
> config, whose `struct module` differs. Their `module_layout` CRC
> (`0x1e5b7ab7` on the G34) does **not** apply to the running vendor
> kernel (`0xfe3c41cc`); applying it would break a correct build.
> Always identify which batch a device CRC came from. The
> `build-gki-5-4` target is the opposite case: a true GKI build
> (kernel/common `android12-5.4`, `gki_defconfig`) whose
> `module_layout 0x2f279e7b` is the KMI value — correct for a
> self-built GKI kernel with its exact release string, wrong for
> every QGKI vendor device above.

`disagrees about version of symbol` together with
`Unknown symbol (err -22)` at load time means a CRC mismatch, not a
missing symbol. If symbols already proven identical to stock modules
also disagree, suspect the wrong variant file or a non-stock kernel.

## Reserved / config-only targets

- **Android GKI android11-5.4** — a different KMI from the
  android12-5.4 target above (`module_layout 0x1e5b7ab7` vs
  `0x2f279e7b`); a future separate target, not built yet. There is
  no `android13-5.4` branch in kernel/common.

- **Moto G55** — [`kernel-5.4/moto/g55/`](kernel-5.4/moto/g55/README.md)
  is a placeholder. Starting the port needs device evidence:
  `uname -a`, build fingerprint, and ideally a `boot.img` link.

## Tools

- [`tools/compare_elf.py`](tools/compare_elf.py) — compares section
  header sizes, MD5/SHA256 hashes and `.modinfo` vermagic of a newly
  compiled `kernelpatch.ko` against a reference prebuilt module:

  ```sh
  python3 tools/compare_elf.py <new.ko> <reference.ko>
  ```

## Device kernel configurations

- **OPPO A5**: [`devices/oppo-a5/`](devices/oppo-a5/) — CI config
  (vanilla 4.9.82 defconfig-derived; no device dump exists),
  `vermagic.txt`, reconstructed `Module.symvers` (reference only).
- **Google Pixel 3**: [`devices/pixel3/`](devices/pixel3/) —
  official `b1c1_defconfig`, the full IKCONFIG extracted from the
  `QQ1A.200205.002` factory kernel, `vermagic.txt`, and the complete
  factory-kernel `Module.symvers` (10,870 CRCs).
- **Motorola Moto G34 5G**: [`devices/moto-g34/`](devices/moto-g34/) —
  dumped `fogos-5.4.274-config`, IKCONFIGs extracted from the 00509
  and 00499 `boot.img` kernels, `vermagic.txt` for all five variants,
  complete `Module.symvers` tables for the 00501, 00513, 00509,
  00499 and Android 15 17303 `boot.img` kernels.
- **HONOR X9a 5G**: [`devices/honor-x9a/`](devices/honor-x9a/) —
  real device `/proc/config.gz` dump (7.1.0.337, supplied
  2026-12-21), `vermagic.txt`, and the full stock `__kcrctab` table
  extracted from the 7.1.0.337 `vmlinux.elf` (13,978 symbols,
  `module_layout 0xb65e8913`, extracted by
  `tools/extract_stock_symvers.py`; replaces the earlier genksyms
  reconstruction). Static blind check now matches all 65
  `__versions` entries, but `CONFIG_MODULE_SIG_FORCE=y` still
  rejects unsigned modules. Also the 7.1.0.227 firmware (5.4.233)
  IKCONFIG and full stock `__kcrctab` CRC table extracted from its
  `boot.img` — direct evidence for a future 233 build, not
  applicable to 274.
- **Sony Xperia 5 III / 10 V**: [`devices/sony-xperia-5-iii/`](devices/sony-xperia-5-iii/)
  and [`devices/sony-xperia-10-v/`](devices/sony-xperia-10-v/) —
  substitute QGKI-merge configs (not device dumps), `vermagic.txt`,
  and reconstructed `Module.symvers`; CRCs unproven against the real
  Sony kernels.
- **HUAWEI P50 Pro / veux / moonstone**:
  [`devices/huawei-p50-pro/`](devices/huawei-p50-pro/),
  [`devices/xiaomi-veux/`](devices/xiaomi-veux/) and
  [`devices/xiaomi-moonstone/`](devices/xiaomi-moonstone/) —
  substitute QGKI-merge configs (not device dumps), `vermagic.txt`,
  and reconstructed `Module.symvers`; CRCs unproven against the real
  device kernels.
- **Android GKI 5.4 (android12-5.4)**: [`devices/gki-5.4/`](devices/gki-5.4/) —
  effective `gki_defconfig` config (not a device dump), `vermagic.txt`,
  and reconstructed `Module.symvers`; CRCs checked against the in-tree
  `android/abi_gki_aarch64.xml` KMI table (see variant README).
- **Xiaomi sunstone (Redmi 22101317C)**:
  [`devices/xiaomi-sunstone/`](devices/xiaomi-sunstone/) — real device
  config dump, `vermagic.txt`, and the complete 13,573-CRC
  `__kcrctab` from the official firmware `boot.img`.

## Contributing device kernel info (new targets)

Have a device / system version that is not in the matrix yet, or a newer
build of one that is? Stock kernel evidence is what turns a substitute-tree
guess into a proven target, and none of it needs root. Open a
[**device kernel info issue**](https://github.com/cybernhl/apatch-kernelpatch-ports/issues/new?template=device-kernel-info.yml)
and follow the ADB steps in the form (Windows/macOS/Linux compatible):
attach `device-info.txt` (required), `device-config.gz` from
`/proc/config.gz` (very important), and optionally
`device-modules.zip` containing one or two stock vendor `.ko` files
(GitHub issues cannot attach `.ko` directly).

What happens next:

1. The `check-device-info-issue` workflow downloads the attachments and
   only parses them (never executes): kernel release and fingerprint
   from the info txt, key `CONFIG_*` values from the config, and
   vermagic / `__versions` CRCs (including `module_layout`) from any
   stock modules. It posts one summary comment on the issue and labels
   it `device-info-checked` or `device-info-incomplete`
   (labels are created automatically by the workflow).
2. A maintainer reviews the summary and decides the source tree, config
   and toolchain for the new kernelrelease, then adds or verifies the
   target. Builds are **not** auto-generated from issue data — picking
   the wrong tree/config automatically would produce a `.ko` that looks
   right and fails on device.

The checker can also be run locally:
`python3 tools/check_issue_attachments.py --attachments-dir DIR --out summary.md`.

## References & acknowledgments

- [bmax121 / KernelPatch](https://github.com/bmax121/KernelPatch) —
  upstream, pinned at `d4c88d6` (`0.13.9-19`)
- [WJNKAC / CVE-2026-43499-OPPO-A5-PBBT30](https://github.com/WJNKAC/CVE-2026-43499-OPPO-A5-PBBT30) —
  OPPO A5 reference source
- [Haoyu-UT / sesame-root](https://github.com/Haoyu-UT/sesame-root)
- [Google factory images](https://developers.google.com/android/images) —
  Pixel 3 `QQ1A.200205.002` stock kernel used for CRC proof
