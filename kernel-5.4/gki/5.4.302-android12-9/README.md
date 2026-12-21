# Android GKI 5.4 (android12-5.4) — 5.4.302-android12-9-g250657e3e4fa

Self-built GKI target, not a device target. Evidence verified
2026-12-21 from a kernel/common sparse clone:

- Only `android11-5.4` and `android12-5.4` exist in kernel/common
  (no `android13-5.4`). This target uses **android12-5.4** head
  `250657e3e4fa0189d0ebf710093551ba4a1ea9c1`
  ("Merge tag 'android12-5.4.302_r00' into android12-5.4"),
  Makefile 5.4.302, KMI `5.4-android12-9`
  (`KMI_GENERATION=9` in `build.config.common`),
  `module_layout` CRC `0x2f279e7b` per
  `android/abi_gki_aarch64.xml`.
- `android11-5.4` is a different KMI (`module_layout 0x1e5b7ab7`)
  and would be a separate future target.
- `gki_defconfig`: `CFI_CLANG=y`, `LTO_CLANG=y` (Full LTO,
  `THINLTO` off), `SHADOW_CALL_STACK=y`, `MODVERSIONS=y`,
  `KPROBES=y`, `MODULE_UNLOAD=y`, `PREEMPT=y`, no `LOCALVERSION`
  line, no `MODULE_SIG`.
- Clang pin `r416183b` (12.0.5) per `build.config.common`
  `CLANG_PREBUILT_BIN=prebuilts-master/clang/host/linux-x86/clang-r416183b/bin`.

## Applicability limits (read first)

This `.ko` matches a GKI kernel built with exactly the release
string `5.4.302-android12-9-g250657e3e4fa`
(`LOCALVERSION=-android12-9-g250657e3e4fa` set by build.sh).
Factory device GKI kernels carry `-<count>-g<hash>-ab<buildid>`
suffixes and will **not** match vermagic. It is **not applicable**
to this repo's QGKI vendor devices (Moto/HONOR/Sony/HUAWEI/Xiaomi),
whose kernels, configs and CRCs differ — use their own targets.

## Source and config

Build script: [`../apatch/build.sh`](../apatch/build.sh).

- Tree: `https://android.googlesource.com/kernel/common` at the
  pinned commit above (depth-1 fetch by commit).
- Config: `gki_defconfig` only, `LOCALVERSION` overridden to
  `-android12-9-g250657e3e4fa` so kernelrelease is
  `5.4.302-android12-9-g250657e3e4fa` (verified in build.sh).
  One deviation: `CONFIG_UAPI_HEADER_TEST` (enabled by
  gki_defconfig) is disabled because its host hdrtest fails on
  modern glibc (`bits/wordsize.h` not found; same failure as the
  Sony lahaina QGKI target). It does not affect module ABI or
  `struct module` layout. Effective config saved in
  [`devices/gki-5.4/`](../../../devices/gki-5.4/README.md);
  key values survived `olddefconfig` (build.sh asserts
  `CFI_CLANG`, `LTO_CLANG`, `SHADOW_CALL_STACK`, `MODVERSIONS`,
  `KPROBES`, `MODULE_UNLOAD`, `PREEMPT` are all `=y`).
- Toolchain: clang r416183b, downloaded as a googlesource
  `+archive` tarball from `platform/prebuilts/clang/host/linux-x86`
  at commit `3f17560d9bd078537f29294c2bcf80b591821a09`
  (android12-release head, resolved via `git ls-remote`
  2026-12-21; that tree contains `clang-r416183b/`). Extracted
  compiler verified: `Android (7284624, based on r416183b) clang
  version 12.0.5`.
- Patches: 0001–0005 copied as-is from the Sony 5.4 target
  ([`../apatch/patches/`](../apatch/patches/README.md)); they
  apply and build cleanly, no GKI-specific adjustment was needed.
  The cancelled sucompat/SELinux supercall changes are not
  implemented.

## Built module

Reference local build (`bin/` is kept empty in the repo; download
the CI-built `.ko` from the GitHub Actions artifact):

- `bin/gki-5.4.302-android12-9-kernelpatch.ko`, 2,844,392 bytes,
  SHA256
  `9bbc3a1664c697929398073e15a9db7ab767765941d9ff8bcaf41efc4692acbe`
- vermagic `5.4.302-android12-9-g250657e3e4fa SMP preempt mod_unload modversions aarch64`
- `__versions`: 66 entries, `module_layout 0x2f279e7b` — exactly
  the `android/abi_gki_aarch64.xml` value, not forced.
- CRCs vs `android/abi_gki_aarch64.xml`: 54 of the 66
  `__versions` entries are covered by the KMI table and **54/54
  match**; the reconstructed `Module.symvers` (12,286 symbols)
  matches the xml on all 4,698 covered symbols (**4698/4698**).
- `__cfi_check` defined (1,372 bytes), `__cfi_slowpath` imported,
  0 `*.cfi_jt` symbols (clang r416183b Full LTO naming differs
  from the r383902b1 vendor targets, which have 38);
  `.gnu.linkonce.this_module` 896 bytes.
- 65 undefined symbols, all present in the reconstructed
  `Module.symvers`.

## KMI trimming: 12 undefined symbols would not load on real GKI

The GKI build defaults `TRIM_NONLISTED_KMI=1`
(`build.config.gki.aarch64`), so a real GKI kernel only exports
the union of `android/abi_gki_aarch64*` (4,698 symbols). This
build reconstructs `Module.symvers` from all built-in genksyms
CRCs (like the other 5.4 targets), so it links — but **12 of the
65 undefined symbols are absent from the KMI abi lists** and would
be trimmed from a real GKI kernel, so loading there would fail
with unknown-symbol errors:

`__flush_icache_range`, `commit_creds`, `find_task_by_vpid`,
`iterate_dir`, `kernel_read`, `kernel_write`, `prepare_creds`,
`probe_kernel_write`, `register_kprobe`,
`security_secctx_to_secid`, `strndup_user`, `unregister_kprobe`

These are exactly the 12 `__versions` entries not covered by
`abi_gki_aarch64.xml`. build.sh step 6 re-checks this on every
build and prints a `::warning::` listing them. Making the module
loadable on a trimmed GKI kernel would require resolving these
symbols at runtime (e.g. via kallsyms) instead of importing them;
that is out of scope for this target as commissioned.

## Verification status

CRCs are proven against the in-tree KMI table
(`abi_gki_aarch64.xml`, 54/54 covered `__versions` and 4698/4698
covered symvers symbols), and `module_layout` matches exactly.
**Real-GKI loading is untested and, per the trimming section
above, expected to fail** on a stock trimmed GKI kernel due to
the 12 non-KMI undefined symbols, in addition to the vermagic
release-string limit. No `.ko` is committed to `bin/`.
