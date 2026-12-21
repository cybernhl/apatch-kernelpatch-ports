# Building a `.ko` on macOS

> **Status: not verified on a real Mac.** The maintainer's build host
> is Linux; the steps below come from a contributor-provided write-up
> (Moto G34 example) plus the same principles the Linux build scripts
> in this repo follow. Treat exact paths/commands as a starting
> point and expect to adjust them. Corrections from an actual macOS
> build are welcome.

Building a Linux kernel module (`.ko`) depends on the kernel build
system (Kbuild). Before Kbuild can produce an ARM64 `.ko`, it first
compiles small **host tools** on the build machine — most importantly
`modpost`, which processes module symbol CRCs
(`CONFIG_MODVERSIONS`) and generates the `.mod.c` file. Those host
tools are written for a Linux host, so building on macOS hits
platform differences that a Linux CI runner never sees.

## Automated script: `tools/build-macos.sh`

`tools/build-macos.sh` wraps the steps below with auto-detection.
It is **not yet verified on a real Mac**; `--dry-run` exercises the
detection logic without changing anything.

```bash
tools/build-macos.sh --dry-run     # detect OS/brew/GNU tools/case-sensitivity/clang
tools/build-macos.sh --yes         # auto `brew install` missing formulae
TARGET=moto-g34-00501 \
KERNEL_SRC=~/kernel-msm \
CONFIG=devices/moto-g34/fogos-5.4.274-config \
SYMVERS=devices/moto-g34/moto-g34-5.4.274-Module.symvers \
LKM_SRC=~/KernelPatch/kernel \
  tools/build-macos.sh             # --mode=symvers (default) or --mode=descend
```

What it detects/handles: non-macOS host (points at the per-target
Linux `build.sh`), Rosetta 2 on Apple Silicon (the Darwin
`clang-r383902b` prebuilt is x86_64-only), Xcode Command Line
Tools / `python3` / `perl`, Homebrew presence, GNU make/sed vs BSD, `dtc`,
`bc`, `flex`, `bison >= 3` (stock macOS bison is 2.3), PATH order
so GNU tools win, case-insensitive work directory (warns and shows
the case-sensitive sparse-image commands, does not create one),
Darwin AOSP Clang download (`clang-r383902b` from the
`android11-release` darwin-x86 prebuilts; note the Linux device
pin is `r383902b1` and the Darwin tree has no `b1`, so the script
prints the compiler version for you to confirm — or set
`CLANG_DIR` to an existing toolchain), the `<elf.h>` shim,
idempotent `file2alias.c` `uuid_t` fix and TEE-entry stub,
commenting out unneeded `sortextable`/`extract-cert`/
`insert-sys-cert` host tools in `scripts/Makefile`, an assertion
that `CONFIG_CFI_CLANG`/`LTO_CLANG`/`MODVERSIONS`/`KPROBES` survive
`olddefconfig`, and post-build vermagic / `__versions` CRC-vs-
`Module.symvers` / CFI verification. It never uses `sudo` and never strips
`.BTF`.

## Why macOS is harder than Linux CI

1. **No `<elf.h>`** — macOS system headers do not ship the
   Linux/GNU `<elf.h>` that `scripts/mod/` includes.
2. **`uuid_t` header conflict** — macOS `<unistd.h>` /
   `<uuid/uuid.h>` defines `uuid_t` in a way that collides with the
   `uuid_t` struct in the kernel's `scripts/mod/file2alias.c`
   (duplicate definition).
3. **Unneeded Linux host dependencies** — a kernel build also
   compiles host tools such as `extract-cert` (module signing),
   which need OpenSSL development libraries on macOS, even though
   building a third-party LKM does not need them at all.
4. **BSD userland** — Kbuild assumes GNU `make` and GNU `sed`;
   the BSD versions shipped with macOS are not compatible.
5. **Case-insensitive filesystem** — the default APFS volume is
   case-insensitive, which can break kernel trees that contain
   paths differing only by case. A case-sensitive volume/image for
   the kernel source and output directories avoids this class of
   failure.
6. **Missing build utilities** — `dtc`, `bc`, `flex`, and `bison`
   are not part of a stock macOS install; install them (e.g. via
   Homebrew) and make sure the GNU variants win in `PATH`.

On GitHub Actions (Ubuntu Linux) none of this applies: install the
pinned Clang and build natively. Locally on macOS, the host-tool
fixes below are the price of running `make` directly instead of
using a Linux VM/container.

## Step 1: AOSP Darwin Clang matching the device kernel

The example device (Moto G34) ships a kernel built with
`CONFIG_CFI_CLANG=y`. Clang emits CFI type hashes / jump tables
whose values are tied to the compiler version and CFI scheme. A
module built with a different Clang (for example a much newer NDK
Clang) can carry CFI hashes that do not match the running kernel;
calls through CFI-checked function pointers then fail in
`__cfi_slowpath`, and module load / execution fails (the exact
outcome — oops, panic, or a rejected load — depends on the kernel's
CFI failure configuration; it is not automatically a reboot).

Download the **Darwin build of the exact AOSP Clang** the device
kernel was built with — for Moto G34 that is Clang 11.0.2
(**r383902b1**) — and put it somewhere stable, e.g.
`/tmp/dfbuild/clang-r383902b1-darwin`. Other targets in this repo
pin their own toolchain (see each target's `build.sh` / README);
use that target's version, not this example's.

## Step 2: Kernel source, device config, and `Module.symvers`

A module build needs the kernel headers/data structures, the
device's exact build configuration (`CONFIG_MODVERSIONS=y`,
`CONFIG_CFI_CLANG=y`, …), and the symbol CRC table:

- Fetch the closest matching kernel source. Example: Motorola
  `kernel-msm` 5.4 (holi) for Moto G34. Other targets substitute
  their own tree — see the target matrix in the root README.
- Copy the device-extracted config (example:
  `devices/moto-g34/fogos-5.4.274-config`) to `.config` in the
  output directory, adjusting only `LOCALVERSION` /
  `CONFIG_LOCALVERSION_AUTO` so `kernelrelease` matches the
  device exactly.
- Place the device `Module.symvers` (example:
  `devices/moto-g34/moto-g34-5.4.274-Module.symvers`) in the
  **output directory** (`$OUT_DIR/Module.symvers`) so `modpost`
  writes the device kernel's real symbol CRCs into the module's
  `__versions` section.

`modules_prepare` alone is **not** enough for these kernels: with
`CONFIG_MODVERSIONS=y` and no CRC source, `__versions` comes out
empty and the module will not load. Pick one of the two routes this
repo uses:

- **Descend route (what the Linux `build.sh` scripts do):** compile
  the built-in kernel objects (skipping the memory-heavy final
  ThinLTO `vmlinux` link) and reconstruct `Module.symvers` from the
  per-object genksyms `.symversions` CRCs, then build the LKM
  against that table.
- **Boot-symvers route:** when a `Module.symvers` extracted from the
  real device kernel (`__kcrctab`, e.g. from `boot.img`) is
  available, feed it to `modpost` directly and **assert** that every
  CRC in the finished `.ko` matches that table (see Verification).

Either way, the CRCs in the shipped `.ko` must be proven against
device evidence, not assumed from the substitute tree.

## Step 3: macOS host fixes

So that Kbuild's host tools (especially `modpost`) compile on
Darwin:

1. Provide a GNU `<elf.h>` in a private include directory, e.g.
   `/tmp/dfbuild/hostinc/elf.h`, and pass it via
   `HOSTCFLAGS="-I/tmp/dfbuild/hostinc"`.
2. Patch `scripts/mod/file2alias.c`: rename the kernel `uuid_t`
   (via an injected `#define uuid_t kernel_uuid_t`) to avoid the
   macOS `<unistd.h>` / `<uuid/uuid.h>` naming conflict, and stub
   out the TEE entry (`do_tee_entry` wrapped in `#if 0` plus a stub
   returning 0) that Android modules do not use.
3. Comment out host tools the LKM build does not need in
   `scripts/Makefile` — the `hostprogs-... += sortextable`,
   `+= extract-cert`, and `+= insert-sys-cert` lines — instead of
   installing their OpenSSL/library dependencies. Necessary tools
   (`modpost` in `scripts/mod/Makefile`, `genksyms`, `kallsyms`)
   are not touched. Note `--mode=descend` vmlinux linking may want
   `sortextable`/`extract-cert` back; restore from the
   `scripts/Makefile.orig-macos` backup if the link step asks.

`tools/build-macos.sh` applies all of these automatically and
idempotently (marker comments, `.orig-macos` backups).

Keep these as local host-only patches; they must not change target
code generation, config, or CRCs.

## Step 4: Build

Example `kbuild.sh` for the Moto G34 layout (adjust paths, tree,
config, symvers, and Clang version per target):

```bash
#!/bin/bash
set -euo pipefail

# 1. AOSP Clang matching the device kernel (Moto G34: r383902b1)
export PATH="/tmp/dfbuild/clang-r383902b1-darwin/bin:$PATH"

KERNEL_SRC="/tmp/dfbuild/motorola-kernel"
OUT_DIR="/tmp/dfbuild/motorola-out"
LKM_SRC="/path/to/kernelpatch-lkm"   # patched KernelPatch LKM source
HOST_INC="/tmp/dfbuild/hostinc"

# 2. Prepare Kbuild headers and the macOS-built host tools (modpost).
#    Place the device .config and Module.symvers in $OUT_DIR first.
make -C "$KERNEL_SRC" O="$OUT_DIR" \
     ARCH=arm64 \
     CC=clang \
     CLANG_TRIPLE=aarch64-linux-gnu- \
     CROSS_COMPILE=aarch64-linux-gnu- \
     LLVM=1 LLVM_IAS=1 \
     HOSTCFLAGS="-I${HOST_INC}" \
     modules_prepare

# 3. Build the LKM (.ko)
make -C "$KERNEL_SRC" O="$OUT_DIR" \
     M="$LKM_SRC" \
     ARCH=arm64 \
     CC=clang \
     CLANG_TRIPLE=aarch64-linux-gnu- \
     CROSS_COMPILE=aarch64-linux-gnu- \
     LLVM=1 LLVM_IAS=1 \
     HOSTCFLAGS="-I${HOST_INC}" \
     modules
```

Notes:

- Use GNU `make` (`gmake` from Homebrew) if the system `make`
  misbehaves; Kbuild Makefiles assume GNU extensions.
- If the descend route is used, the built-in-object compile and
  symvers reconstruction happen between steps 2 and 3, mirroring
  the target's Linux `build.sh`.

## Step 5: Do not strip like a userspace binary

Do **not** run an aggressive `llvm-objcopy --strip-unneeded` that
removes sections such as `.BTF` / `.BTF.base`, `.comment`, or
`.llvm_addrsig` just to shrink the file. The CI artifacts in this
repo are **not stripped**, and KernelPatch may rely on debug/BTF
information to locate symbols; a stripped local build can behave
differently from the CI build even with identical CRCs. If size
matters, compare against the CI artifact first and keep any
stripping minimal and deliberate.

## Verification

Before trusting a macOS-built `.ko`, check it the same way CI
output is checked:

1. **Vermagic** — must equal the device `kernelrelease` exactly
   (including any `-dirty` suffix):
   `llvm-readelf -p .modinfo <module>.ko` (look at `vermagic=`).
2. **Symbol CRCs** — parse the `__versions` section (64-byte
   entries: `unsigned long` CRC + 56-byte name; do not string-search
   the file, debug info contains misleading copies) and compare
   every entry against the device `Module.symvers`, including
   `module_layout`. All entries must match; a single mismatch is a
   `disagrees about version of symbol` load failure.
3. **CFI artifacts** — for `CONFIG_CFI_CLANG=y` targets, confirm
   `__cfi_check` is defined, `*.cfi_jt` symbols are present in
   `.text`, and `__cfi_slowpath` is imported
   (`llvm-nm <module>.ko | grep -E '__cfi|\\.cfi_jt'`). A module has
   no separate `.cfi_jt` section; the jump tables are
   `name.cfi_jt` symbols merged into `.text`.
4. **Compare with CI** — size, vermagic, `__versions` count, and
   undefined-symbol set should match the GitHub Actions artifact
   for the same target.

Real-device `insmod` remains the final proof; check `dmesg` first
for unknown symbol / symbol version / CFI failures.

## Summary: CI (Linux) vs local macOS

| | GitHub Actions (Linux) | Local macOS |
|---|---|---|
| Host tools (`modpost`, …) | Build natively, no patches | Need `elf.h`, `uuid_t` fix, disabled `extract-cert`/SELinux tools |
| Userland | GNU make/sed by default | Install GNU variants; BSD tools are incompatible |
| Filesystem | Case-sensitive | Default APFS is case-insensitive — use a case-sensitive volume |
| Toolchain | Pinned Linux AOSP Clang | Pinned **Darwin** AOSP Clang, same revision as the device kernel |
| Output | Artifact `.ko`, not stripped | Must match CI vermagic/CRCs/CFI; do not strip `.BTF` etc. |

If the host fixes become a burden, building inside a Linux
VM/container on the Mac — i.e. reproducing the CI environment — is
the lower-maintenance alternative; the target `build.sh` scripts
then run unchanged.
