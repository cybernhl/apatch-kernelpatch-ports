# Pixel 3 (blueline) 4.9.185 KernelPatch LKM

Target device (from `uname -a` / build fingerprint):

- Device: Google Pixel 3 (`blueline`, SDM845)
- Android: 10, build `QQ1A.200205.002`, security patch 2020-02-05
- Kernel: `4.9.185-g15c0389f9d0d-ab6076840`
  (`#0 SMP PREEMPT Mon Dec 16 20:48:48 UTC 2019 aarch64`)

## Source and config (official)

- Kernel source: `https://android.googlesource.com/kernel/msm`
  - Exact commit: `15c0389f9d0da50d0346b4a4b8cee739c3d13a61`
    (the `g15c0389f9d0d` in the device kernel release; merge commit
    "Feb 2020.1", parent is the `android-msm-crosshatch-4.9-android10-qpr1` head)
  - `build.config.bluecross` in that tree sets `DEFCONFIG=b1c1_defconfig`
    and includes `build.config.common.clang`
    (`CC=clang`, `CLANG_TRIPLE=aarch64-linux-gnu-`)
  - `build.config.common` pins clang `r353983c` and the
    `aarch64-linux-android-4.9` / `arm-linux-androideabi-4.9` GCC prebuilts
- Config: `arch/arm64/configs/b1c1_defconfig` as-is, with only:
  - `CONFIG_LOCALVERSION="-g15c0389f9d0d-ab6076840"`
  - `CONFIG_LOCALVERSION_AUTO=n` and an empty `.scmversion`, so
    `kernelrelease` is exactly `4.9.185-g15c0389f9d0d-ab6076840`
- Notable official config values that matter for the module:
  `CONFIG_LTO_CLANG=y`, `CONFIG_CFI_CLANG=y`, `CONFIG_SHADOW_CALL_STACK=y`,
  `CONFIG_MODVERSIONS=y`, `CONFIG_MODULE_UNLOAD=y`,
  `CONFIG_TRACEPOINTS=y`, `CONFIG_EVENT_TRACING=y`, `CONFIG_TRACING=y`,
  `CONFIG_THREAD_INFO_IN_TASK=y`, `CONFIG_PREEMPT=y`, `CONFIG_SMP=y`;
  `CONFIG_MODULE_SIG` is not set, `CONFIG_FUNCTION_TRACER` is not set
  (so `CONFIG_FTRACE_MCOUNT_RECORD` / `CONFIG_CONSTRUCTORS` are unset).

Because `CONFIG_MODVERSIONS=y`, a `modules_prepare`-only build is not
enough: it produces an empty `__versions` section. All built-in kernel
objects are compiled first (`vmlinux_prereq`, avoiding the memory-heavy
final ThinLTO `vmlinux` link), and `Module.symvers` is reconstructed
from the per-object `*.symversions` genksyms CRCs (10,812 symbols, no
conflicts), so the external module gets real symbol CRCs.

## Patches

Upstream KernelPatch is pinned at `d4c88d6`
(`bmax121/KernelPatch`, `0.13.9-19-gd4c88d6`), same as the OPPO A5 target.
Patches are applied in order:

1. `0001-kp49-device-compat.patch` — shared 4.9 compat layer from the
   OPPO A5 target.
2. `0002-kp49-argv-semantics.patch` — shared SUPERCMD vs `su`/`apd`
   argv-semantics fix from the OPPO A5 target.
3. `0003-pixel3-blueline-official-config.patch` — Pixel 3 differences:
   - Do **not** force `-DCONFIG_TRACEPOINTS/EVENT_TRACING/TRACING/
     CONSTRUCTORS/FTRACE_MCOUNT_RECORD`. Those forced macros were an
     OPPO A5 workaround for a build tree whose `.config` did not match
     the device. With the official `b1c1_defconfig`, `autoconf.h`
     already describes the device layout; forcing `CONSTRUCTORS` /
     `FTRACE_MCOUNT_RECORD` (unset on Pixel 3) would shift `mod->exit`.
   - Add `-Wno-error=missing-braces` so the full `kpm/` objects build
     under `CONFIG_CC_WERROR=y` with clang 9.

4. `0004-pixel3-4.9-cfi-runtime.patch` — real-device runtime fixes:
   - 4.9 `.rodata` patching via `kimage_voffset` + `__set_fixmap(FIX_TEXT_POKE0)`
     because the linear alias is read-only under `CONFIG_DEBUG_RODATA=y`.
   - Clang CFI bypass for hook/trampoline pages (`kp_hook_mem_allowed`).
   - `no_sanitize("cfi")` on the 4.9 syscall passthrough handlers, whose
     3-arg/2-arg `SyS_execve`/`SyS_truncate` ABI does not match the generic
     6-arg syscall function pointer type.
   - `getname_flags` path redirect done in-place on 4.9 (avoids an indirect
     CFI-checked `getname_kernel()` call), plus SELinux permissive supercall
     `0x1113` required by the DirtyFrag bootstrap.
   - `-UCC_HAVE_ASM_GOTO` for `CONFIG_CFI_CLANG=y` 4.9 kernels: Pixel 3 was
     built with Clang 9.0.3 without `HAVE_JUMP_LABEL`, so its `struct module`
     has `exit@0x300` / `refcnt@0x308`; newer Clang would shift `exit` to
     `0x308` and overwrite `refcnt`, producing `module_put` WARNING and
     `[permanent]`.

Unlike the OPPO A5 CI build, the `kpm/` objects are **not** pruned here:
all 22 objects build, so there are no unresolved `kp_kpm_*` symbols.
The only undefined symbols are normal kernel exports.

## Result

- `kernelpatch.ko`: ELF64 relocatable, AArch64, KernelPatch 0.13.9
- `vermagic=4.9.185-g15c0389f9d0d-ab6076840 SMP preempt mod_unload modversions aarch64`
- `.gnu.linkonce.this_module` is `0x380` bytes, with the
  `cleanup_module` relocation at offset `0x300`

See `apatch/build.sh` for the reproducible build steps.

Prebuilt module committed for convenience (same convention as Moto G34):
`bin/pixel3-blueline-4.9.185-kernelpatch.ko`,
sha256 `57b26620a7357ee70b7a746c92912979c2537fa87fbf7484f84367527cdc2535`.
CI rebuilds `bin/kernelpatch.ko` from source and uploads it as the
`kernelpatch-pixel3-4.9.185-ko` artifact.

Real-device verification on Pixel 3 (2026-12-22, booted with DirtyFrag
`bootstrap`/`apd`): `insmod` loads `kernelpatch` with refcnt `0` (no
`module_put` WARNING, no `[permanent]`), `apd late-load` succeeds, supercall
`0x1113` clears SELinux enforcing (`sc_permissive_ret=0`, `is_apd=1`), and
`/data/user_de/0/df.root/dfm6` is created (`ksud start: SUCCESS`).

## Verification

Symbol CRCs were verified against the stock kernel from the official
factory image (2026-12-16):

- Source: Google factory image `blueline-qq1a.200205.002-factory-25feefff.zip`
  (`https://dl.google.com/dl/android/aosp/blueline-qq1a.200205.002-factory-25feefff.zip`,
  Android 10, Feb 2020, SHA256 prefix `25feefff`).
- Only `boot.img` (67,108,864 bytes) was extracted from the nested
  image zip (via HTTP Range); its LZ4 kernel carries the version
  string `Linux 4.9.185-g15c0389f9d0d-ab6076840` built with clang
  `r353983c`, matching the target device.
- The kernel Image was restored to ELF with `vmlinux-to-elf` and
  `__ksymtab` / `__kcrctab` parsed: 10,870 exported-symbol CRCs.
  Note: on 4.9 the CRC values live in the kernel Image as relocation
  addends and the `__kcrctab` slots themselves are 0; they are filled
  in by relocation at boot. Reading the raw slots without applying
  relocations yields zeros, not the real CRCs.
- All 57 `__versions` CRCs in the committed
  `bin/pixel3-blueline-4.9.185-kernelpatch.ko`
  (sha256 `57b26620a7357ee70b7a746c92912979c2537fa87fbf7484f84367527cdc2535`)
  match the stock kernel: **57/57 identical, 0 different**.
  Key values: `module_layout 0xc17c1c8f`, `snprintf 0x28318305`,
  `memset 0xdcb764ad`, `printk 0x985558a1`.

So no CRC override is needed or applied; the genksyms CRCs from the
official source commit agree with the shipped kernel. Real-device loading
and `ksud start: SUCCESS` verification are complete on the Pixel 3 target.
