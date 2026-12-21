# Android GKI 5.4 (android12-5.4) evidence

Self-built GKI target evidence, not a device dump. Sources verified
2026-12-21 from kernel/common (`android12-5.4` head
`250657e3e4fa0189d0ebf710093551ba4a1ea9c1`, 5.4.302, KMI
5.4-android12-9; no `android13-5.4` exists, `android11-5.4` is a
different KMI with `module_layout 0x1e5b7ab7`):

- `vermagic.txt` — full module vermagic for kernelrelease
  `5.4.302-android12-9-g250657e3e4fa`. Factory device GKI kernels
  carry `-<count>-g<hash>-ab<buildid>` suffixes and will not match;
  this target is not applicable to the repo's QGKI vendor devices.
- `gki-5.4.302-android12-9-config` — **not a device dump.**
  Effective post-`olddefconfig` config of `gki_defconfig` from the
  pinned kernel/common commit, `LOCALVERSION` overridden to
  `-android12-9-g250657e3e4fa`, `CONFIG_UAPI_HEADER_TEST` disabled
  (host hdrtest fails on modern glibc; no ABI effect). Key values:
  `CFI_CLANG=y`, `LTO_CLANG=y` (Full LTO), `SHADOW_CALL_STACK=y`,
  `MODVERSIONS=y`, `KPROBES=y`, `MODULE_UNLOAD=y`, `PREEMPT=y`,
  no `MODULE_SIG`. Compiler recorded in the config:
  `Android (7284624, based on r416183b) clang version 12.0.5`
  (the `build.config.common` pin).
- `gki-5.4.302-android12-9-Module.symvers` — reconstructed from
  genksyms CRCs of built-in objects (12,286 symbols,
  `module_layout 0x2f279e7b`). Checked against the in-tree
  `android/abi_gki_aarch64.xml`: all 4,698 covered symbols match
  (4698/4698), including `module_layout`. The remaining symbols
  are outside the KMI table; a real GKI kernel built with
  `TRIM_NONLISTED_KMI=1` (the `build.config.gki.aarch64` default)
  does not export them. In particular 12 of the built module's 65
  undefined symbols are absent from the union of
  `android/abi_gki_aarch64*` and would fail to load on a trimmed
  GKI kernel — see the variant README for the exact list.

See
[`kernel-5.4/gki/5.4.302-android12-9/`](../../kernel-5.4/gki/5.4.302-android12-9/README.md)
for the full target record.
