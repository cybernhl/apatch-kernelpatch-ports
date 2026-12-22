# Moto G34 (fogos) — KernelPatch LKM for kernel 5.4

Variants (one directory per exact kernelrelease, each with its own
prebuilt `.ko` and evidence status):

- [`5.4.274-moto-00501-g81277149b75b/`](5.4.274-moto-00501-g81277149b75b/README.md) — primary device
- [`5.4.254-moto-00509-g37ced30109f0/`](5.4.254-moto-00509-g37ced30109f0/README.md) — second device
- [`5.4.254-moto-00513-g0ce9abe20871/`](5.4.254-moto-00513-g0ce9abe20871/README.md) — boot.img kernel build

All variants share `apatch/build.sh` and `apatch/patches/` in this
directory so they cannot drift apart.

APatch KernelPatch (`kernelpatch.ko`) ported to the Moto G34 5G
(`fogos`, SM6375/holi) non-GKI vendor kernel 5.4, modelled on
`kernel-4.9/oppo-a5-4.9.82` but re-derived against 5.4 — most 4.9 shims
are unnecessary or harmful on 5.4 (see `apatch/patches/README.md`).

## Targets

| | Primary | Second device | boot.img build |
|---|---|---|---|
| uname | `5.4.274-moto-00501-g81277149b75b` | `5.4.254-moto-00509-g37ced30109f0` | `5.4.254-moto-00513-g0ce9abe20871` |
| fingerprint | `motorola/fogos_gn/fogos:14/U1UGS34.23-82-4-6/e2de7a-25076f:user/release-keys` | `motorola/fogos_gn/fogos:14/U1UGS34.23-82-4-5/97ccf-085bc:user/release-keys` | (boot.img only) |
| compiler | clang 11.0.2, Android 6877366 / r383902b1, LLD 11.0.2 | (assumed same) | (assumed same) |
| config | `devices/moto-g34/fogos-5.4.274-config` (device dump) | same dump (no 254 dump exists) | same dump |

## Source honesty boundary

The exact device commits (`81277149b75b`, `37ced30109f0`) are **not**
published in `MotorolaMobilityLLC/kernel-msm`: the GitHub API returns
422 for both, and there is no `82-4-5`/`82-4-6` branch or tag among its
571 branches / 2192 tags. The build therefore uses the closest published
same-SUBLEVEL android-14 holi trees:

- 5.4.274: `e76be71acd1874090dd2c4ff0cc6d2c39c13fc56`
  (`android-14-release-u1ufns34.41-98-3-11`, contains
  `moto-holi-fogos.config`; smallest divergence from the published fogos
  head `43c500e2…`, ahead 2330 / behind 507)
- 5.4.254: `3f16e8ceb230d7932edd4a4b83585586eb1ea57c`
  (`android-14-release-u1tcs34.22-64-6-1`)

with the device's dumped config (only `LOCALVERSION` overridden so
`kernelrelease` matches the device character-for-character) and the
device's exact clang. `olddefconfig` against the 274 tree changes the
dumped config only by the `LOCALVERSION` override plus
`CONFIG_RELR`/`CONFIG_TOOLS_SUPPORT_RELR` defaults. Symbol CRCs are real
genksyms output from that tree's built-in objects. For 5.4.274 they are
now proven against the device itself, and for 5.4.254 against a
5.4.254 `boot.img` kernel of a nearby build (see Verification below);
real-device loading itself is still to be confirmed (`dmesg`: unknown
symbol / symbol version / CFI messages first).

## Verification (5.4.274 CRCs against factory modules, 2026-12-16)

The device has no `Module.symvers` under `/vendor/lib/modules/` (only
factory `.ko` files plus `modules.alias/blocklist/dep/load/softdep`;
`modules.symbols` is a depmod alias table and carries no CRCs). The
`__versions` sections of all 65 factory modules copied from the rooted
5.4.274 device's `/vendor/lib/modules/` were therefore unioned:

- Factory vermagic confirmed: `5.4.274-moto-00501-g81277149b75b`.
- Union: 1702 symbols, no conflicting CRCs.
- `module_layout` = `0xfe3c41cc` — identical to this build's CRC,
  confirmed on-device.
- This build's 62 `__versions` entries: 47 are present in the factory
  union and **all 47 match exactly (0 mismatches)**.
- 15 entries are not used by any factory vendor module (mostly GPL
  exports): `__put_cred`, `security_secctx_to_secid`, `prepare_creds`,
  `find_task_by_vpid`, `commit_creds`, `prepare_kernel_cred`,
  `strndup_user`, `strncpy_from_user`, `iterate_dir`, `strscpy`,
  `vfs_llseek`, `probe_kernel_write`, `__flush_icache_range`,
  `unregister_kprobe`, `register_kprobe`. They are covered by the
  boot.img kernel comparison below.
- `0x1e5b7ab7` (an earlier candidate for `module_layout`) is the
  `module_layout` CRC of the GKI modules under
  `/vendor/lib/modules/5.4-gki/` on the same device (206 modules,
  `__versions` union of 3104 symbols). Those are built with the GKI
  config, whose `struct module` differs from the vendor kernel's, so
  the value does not apply to the running vendor kernel and is **not**
  used here.

### Boot.img kernel `__kcrctab` comparison (62/62)

The 5.4.274 device's `boot.img` (`U1UGS34.23-82-4-6`) kernel Image was
unpacked and restored to an ELF with `vmlinux-to-elf`; its
`__ksymtab`/`__kcrctab` tables (7276 + 6084 = 13360 exported-symbol
CRCs) were compared entry-by-entry against this build's 62
`__versions` entries:

- **62/62 identical, 0 mismatches, 0 missing** — including all 15
  entries the factory vendor modules do not cover.
- Key values, all equal to this build's: `module_layout`
  `0xfe3c41cc`, `snprintf` `0x656e4a6e`, `memset` `0xdcb764ad`,
  `register_kprobe` `0x3ce77caf`, `unregister_kprobe` `0xeb3f8466`,
  `prepare_creds` `0xa2823e32`, `commit_creds` `0x2b5b9684`,
  `iterate_dir` `0x1762315a`.

So the substitute tree's genksyms CRCs agree with the real 5.4.274
vendor kernel on every symbol this module imports; no CRC override is
needed or applied.

### 5.4.254 boot.img kernel `__kcrctab` comparison (62/62, 2026-12-17)

A shared 5.4.254 `boot.img` was unpacked the same way. Its kernel
version string is `Linux 5.4.254-moto-00513-g0ce9abe20871` — note this
is **not** the second device's exact build
(`5.4.254-moto-00509-g37ced30109f0`); the vermagic differs, so this
comparison proves CRC agreement against the 00513 kernel, and the 00509
device itself still stands on real-device loading. Same SUBLEVEL and
config series make identical CRCs very likely. The restored ELF's
`__kcrctab` tables (7273 `EXPORT_SYMBOL` + 6077 `EXPORT_SYMBOL_GPL` =
13350 exported-symbol CRCs) were compared against
`moto-g34-5.4.254-moto-00509-kernelpatch.ko`'s 62 `__versions`
entries (the 00513 build produces identical CRCs; only vermagic
differs, and it now has its own variant directory and `.ko`):

- **62/62 identical, 0 mismatches, 0 missing.**
- `module_layout` = `0xfe3c41cc`, the same as 5.4.274.

A full `Module.symvers` reconstructed from that kernel's `__kcrctab`
(13350 lines, SHA256
`0fb0b885bb9e82b09c225c4c4053a83e4aaa582ea83738fba35a425ae2c3ff02`)
was delivered separately; it is not committed here.

Real-device loading of `kernelpatch.ko` itself is still unverified.

## Build

```sh
bash apatch/build.sh                              # 5.4.274-moto-00501
TARGET=5.4.254-moto-00509 bash apatch/build.sh    # second device
TARGET=5.4.254-moto-00513 bash apatch/build.sh    # boot.img build
TARGET=5.4.249-moto-00499 bash apatch/build.sh    # boot.img build
# legacy aliases: TARGET=5.4.274 / TARGET=5.4.254 (00501 / 00509)
```

Host needs: `git curl make gcc python3 flex bison bc libelf-dev cpio
xz-utils gcc-aarch64-linux-gnu` (the cross gcc prefix is only used for
Kconfig compiler probes; compilation is clang/lld). The script fetches
the pinned clang, kernel tree and KernelPatch `48c21d7` (0.14.0 tag;
**this `kp-0.14.0-moto-00501` test branch only, trial-built for the
00501 variant — master and every other target, including the other
Moto variants sharing this script, remain on `d4c88d6` / 0.13.9-19
and are not upgraded here**), applies `apatch/patches/000*.patch` in order with
`git apply --check` (hard failure on conflict), verifies
`kernelrelease`, compiles the vmlinux built-in archives to reconstruct
`Module.symvers` from `.symversions` (the full ThinLTO vmlinux link is
avoided; this tree has no `vmlinux_prereq` target), then builds the full
LKM object set including `kpm/` — nothing is pruned.

Output: `apatch/.work-<target>/moto-g34-<target>-kernelpatch.ko`.
Each variant's `bin/` is where a local build writes its `.ko` (named
with the moto build number so variants cannot be mixed up); `bin/` is
kept empty in the repo. CI rebuilds fresh and uploads each `.ko` at the
root of its artifact zip with `patches/` alongside — download the
artifact to get the CI-built `.ko`.

## Patches (one-line reasons; full audit in `apatch/patches/README.md`)

- `0001-kp54-build-compat.patch` — make it compile/link on 5.4 vendor:
  `CONFIG_KP_54_COMPAT` opt-in, `fallthrough`/`copy_to_kernel_nofault`
  shims, kprobe recovery of unexported `kallsyms_lookup_name`, unexported
  `__set_fixmap`/`find_get_task_by_vpid` workarounds (cache flush is
  upstream 0.14.0 inline asm), upstream `PTE_GP` guard fix. No forced
  `-DCONFIG_*` defines.
- `0002-kp54-supercall-semantics.patch` — OPPO-proven semantics, version
  independent: package-config reload supercall + allowlist clear on
  reload, SELinux translabel as soft failure (root survives a missing
  magisk domain).
- `0003-kp54-execve-argv-semantics.patch` — OPPO 0002 two-path argv
  semantics in pt_regs form: SUPERCMD consumes protocol argv → sh; plain
  su leaves `argv[1..]` for apd; filename swapped via `getname_kernel`
  (0005: in-place `fn->name` overwrite), never by overwriting the
  caller's buffer or user stack.
- `0004-kp54-pmd-sect-phys.patch` — 5.4 arm64 PMD section blocks as
  leaves in `kp_phys_from_virt` (no `pmd_leaf()` on 5.4).
- `0005-kp54-panic-fix-selinux-permissive.patch` — init panic fixes
  (exact `__set_fixmap`, `aarch64_insn_patch_text_nosync` core text,
  kimage_voffset fixmap poke, CFI-safe getname redirect),
  `SUPERCALL_SELINUX_PERMISSIVE` (0x1113), kp_trace breadcrumbs.

Each change is tagged in `apatch/patches/README.md` by source:
OPPO-extracted semantics / upstream bug fix / 5.4-vendor discovery /
deliberately-not-carried OPPO shim (with reason).

## Layout

```text
g34/
├── README.md             # this file: shared evidence record
├── 5.4.274-moto-00501-g81277149b75b/
│   ├── README.md
│   └── bin/moto-g34-5.4.274-moto-00501-kernelpatch.ko
├── 5.4.254-moto-00509-g37ced30109f0/
│   ├── README.md
│   └── bin/moto-g34-5.4.254-moto-00509-kernelpatch.ko
├── 5.4.254-moto-00513-g0ce9abe20871/
│   ├── README.md
│   └── bin/moto-g34-5.4.254-moto-00513-kernelpatch.ko
└── apatch/               # shared by all variants
    ├── build.sh          # reproducible build, TARGET-parameterised
    └── patches/
        ├── README.md     # porting work log (read this first)
        ├── 0001-kp54-build-compat.patch
        ├── 0002-kp54-supercall-semantics.patch
        ├── 0003-kp54-execve-argv-semantics.patch
        ├── 0004-kp54-pmd-sect-phys.patch
        └── 0005-kp54-panic-fix-selinux-permissive.patch
```

The variants deliberately share one patch set and parameterised
`build.sh` instead of copying them, so they cannot drift apart; only
the substitute tree (274 vs 254) and `LOCALVERSION` differ per target.

## KernelPatch 0.14.0 trial (kp-0.14.0-moto-00501 branch, 2026-12-22)

This branch rebases `apatch/patches/0001`–`0005` onto KernelPatch
0.14.0 (`48c21d7`) and trial-builds **only** the 00501 variant;
master and all other targets (including the other Moto variants
sharing this script) remain on `d4c88d6` / 0.13.9-19, not upgraded.
Upstream changes absorbed: inline-asm cache maintenance (the
`__flush_icache_range` workaround is gone), the kpscauth su
whitelist reverted upstream (its hunks in 0002/0005 dropped), and
the new task_su path adapted to 5.4's bool-notify `task_work_add`.
Full per-patch conflict record in `apatch/patches/README.md`.

Trial build (clang r383902b1, device config): vermagic exact
`5.4.274-moto-00501-g81277149b75b SMP preempt mod_unload modversions
aarch64`, `version=0.14.0`, 2517736 B (old 2063816 B), SHA256
`d134792947bc99c1f88f073f05e6f61b57dbd236ff374c6e58c3802f3e878f28`,
`__versions` 65 entries matching the device-evidence
`devices/moto-g34/moto-g34-5.4.274-moto-00501-Module.symvers`
65/65 (module_layout `0xfe3c41cc`), 64 undefined symbols all in
symvers, CFI present (`__cfi_check` defined, `__cfi_slowpath`
undefined, 39 `*.cfi_jt`). Real-device loading is still unverified.
