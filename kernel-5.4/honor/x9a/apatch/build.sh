#!/usr/bin/env bash
# Reproducible build: KernelPatch LKM for HONOR X9a 5G (RMO-NX1) kernel 5.4.
#
# Device evidence (Sit, 2026-12-18): MagicOS 7.1.0.337(C185E7R2P4),
# fingerprint HONOR/RMO-NX1/HNRMO-Q:13/HONORRMO-N21/7.1.0.337C185E7R2P4:
# user/release-keys, kernel 5.4.274-qgki-g6bced53b6b8b, SM6375 (holi),
# Android 13.
#
# HONOR does not publish this kernel source (commit 6bced53b6b8b is not
# in any public tree we could locate). Substitute tree: the closest
# published same-SUBLEVEL holi tree (Motorola kernel-msm e76be71a,
# 5.4.274). Config: the real device /proc/config.gz dump supplied
# 2026-12-21 (devices/honor-x9a/honor-x9a-5.4.274-qgki-config),
# replacing the earlier inferred QGKI merge config. Deviations, none
# affecting genksyms types: LOCALVERSION="-qgki-g6bced53b6b8b" with
# LOCALVERSION_AUTO off (device: "-qgki" + AUTO git suffix),
# MODULE_SIG_ALL off and MODULE_SIG_KEY=certs/signing_key.pem (the
# device honor_signing_key.pem is unavailable; MODULE_SIG/FORCE kept).
# NOTE: device config has MODULE_SIG_FORCE=y (sig_enforce=1), so an
# unsigned module is rejected by the kernel (EKEYREJECTED) even with
# correct CRCs/vermagic unless the loading path bypasses signature
# checking. CRCs now come from the stock MagicOS 7.1.0.337 vmlinux.elf
# __kcrctab table (13,978 symbols, module_layout 0xb65e8913), saved in
# devices/honor-x9a/honor-x9a-5.4.274-qgki-Module.symvers (extracted
# with tools/extract_stock_symvers.py). Set USE_GENKSYMS_SYMVERS=1 to
# fall back to the old substitute-tree genksyms reconstruction.
# Toolchain: clang r383902b1, confirmed by the device /proc/version.
#
# Usage: bash build.sh
# Env overrides: WORKDIR, JOBS, KERNEL_SRC, TOOLCHAIN_DIR, KP_DIR
set -eux
trap 'echo "::error file=build.sh,line=$LINENO::build.sh failed: $BASH_COMMAND"' ERR

APATCH_DIR=$(cd "$(dirname "$0")" && pwd)
REPO_ROOT=$(cd "$APATCH_DIR/../../../.." && pwd)
PATCHES_DIR="$APATCH_DIR/patches"
TARGET=5.4.274-qgki
WORKDIR=${WORKDIR:-"$APATCH_DIR/.work-$TARGET"}
JOBS=${JOBS:-3}

KP_REPO=https://github.com/bmax121/KernelPatch.git
KP_PIN=d4c88d6   # 0.13.9-19, same pin as the OPPO A5 4.9 port
KERNEL_REPO=https://github.com/MotorolaMobilityLLC/kernel-msm.git
# Android clang r383902b1 (6877366), the device compiler. The master
# prebuilts path no longer carries it; pin the prebuilts commit.
CLANG_URL=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/e532342f30eadb954c96d19ca6a0edf89a5c65bc/clang-r383902b1.tar.gz
# Note: googlesource +archive tarballs are generated on the fly, so their
# sha256 is not stable across downloads; verify the extracted compiler
# version string instead (below).

KERNEL_COMMIT=e76be71acd1874090dd2c4ff0cc6d2c39c13fc56
KERNEL_BRANCH=android-14-release-u1ufns34.41-98-3-11
LOCALVERSION_SUFFIX="-qgki-g6bced53b6b8b"
EXPECTED_RELEASE="5.4.274-qgki-g6bced53b6b8b"

mkdir -p "$WORKDIR"
# setlocalversion appends "+" for a dirty git tree unless LOCALVERSION is
# set (even empty) in the environment; make command-line vars alone do
# not reach its shell check in CI.
export LOCALVERSION=
TOOLCHAIN_DIR=${TOOLCHAIN_DIR:-"$WORKDIR/clang-r383902b1"}
KERNEL_SRC=${KERNEL_SRC:-"$WORKDIR/kernel-msm-$TARGET"}
KP_DIR=${KP_DIR:-"$WORKDIR/KernelPatch"}
OUT_DIR="$WORKDIR/out-$TARGET"

echo "== [1/6] toolchain clang r383902b1 =="
if [ ! -x "$TOOLCHAIN_DIR/bin/clang" ]; then
  curl -fL --retry 5 --retry-delay 3 --retry-all-errors "$CLANG_URL" -o "$WORKDIR/clang-r383902b1.tar.gz"
  mkdir -p "$TOOLCHAIN_DIR"
  tar -xzf "$WORKDIR/clang-r383902b1.tar.gz" -C "$TOOLCHAIN_DIR"
fi
"$TOOLCHAIN_DIR/bin/clang" --version | head -1
"$TOOLCHAIN_DIR/bin/clang" --version | head -1 | grep -q '6877366 based on r383902b1' || {
  echo "unexpected clang version (want Android 6877366 / r383902b1)" >&2; exit 1; }
export PATH="$TOOLCHAIN_DIR/bin:$PATH"

echo "== [2/6] kernel source ($KERNEL_BRANCH) =="
if [ ! -d "$KERNEL_SRC/.git" ]; then
  mkdir -p "$KERNEL_SRC"
  git -C "$KERNEL_SRC" init -q
  git -C "$KERNEL_SRC" remote add origin "$KERNEL_REPO" 2>/dev/null || true
  if [ -n "$KERNEL_COMMIT" ]; then
    git -C "$KERNEL_SRC" fetch -q --depth 1 origin "$KERNEL_COMMIT"
    git -C "$KERNEL_SRC" checkout -q FETCH_HEAD
  else
    git -C "$KERNEL_SRC" fetch -q --depth 1 origin "$KERNEL_BRANCH"
    git -C "$KERNEL_SRC" checkout -q FETCH_HEAD
  fi
fi
git -C "$KERNEL_SRC" log --oneline -1
head -3 "$KERNEL_SRC/Makefile" | grep -E 'VERSION|PATCHLEVEL|SUBLEVEL'

echo "== [3/6] KernelPatch $KP_PIN + patches =="
if [ ! -d "$KP_DIR/.git" ]; then
  git clone -q "$KP_REPO" "$KP_DIR"
fi
cd "$KP_DIR"
git fetch -q origin "$KP_PIN" 2>/dev/null || true
git checkout -q -f "$KP_PIN"
git clean -xdfq
for p in "$PATCHES_DIR"/000*.patch; do
  echo "apply $(basename "$p")"
  git apply --check "$p"   # fail hard on conflict, never half-apply
  git apply "$p"
done

# Cross binutils prefix is only used for Kconfig compiler probes; all
# real compilation/linking goes through clang/lld (LLVM=1, LLVM_IAS=1).
# aarch64-linux-gnu- works when gcc-aarch64-linux-gnu is installed (CI).
CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
kbuild() {
  make -C "$KERNEL_SRC" O="$OUT_DIR" LLVM=1 LLVM_IAS=1 ARCH=arm64 \
    CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm OBJCOPY=llvm-objcopy \
    OBJDUMP=llvm-objdump READELF=llvm-readelf STRIP=llvm-strip \
    CROSS_COMPILE="$CROSS_COMPILE" CLANG_TRIPLE=aarch64-linux-gnu- \
    HOSTCC=gcc LOCALVERSION= "$@"
}

echo "== [4/6] config (device /proc/config.gz dump, 2026-12-21) =="
mkdir -p "$OUT_DIR"
cp "$REPO_ROOT/devices/honor-x9a/honor-x9a-5.4.274-qgki-config" "$OUT_DIR/.config"
sed -i "s/^CONFIG_LOCALVERSION=.*/CONFIG_LOCALVERSION=\"$LOCALVERSION_SUFFIX\"/; s/^CONFIG_LOCALVERSION_AUTO=y/# CONFIG_LOCALVERSION_AUTO is not set/; s/^CONFIG_MODULE_SIG_ALL=y/# CONFIG_MODULE_SIG_ALL is not set/; s|^CONFIG_MODULE_SIG_KEY=.*|CONFIG_MODULE_SIG_KEY=\"certs/signing_key.pem\"|" "$OUT_DIR/.config"
kbuild olddefconfig >/dev/null
kbuild syncconfig >/dev/null
cp "$OUT_DIR/.config" "$WORKDIR/honor-x9a-effective-config"
grep -E '^CONFIG_(CFI_CLANG|LTO_CLANG|SHADOW_CALL_STACK|MODVERSIONS|KPROBES|PREEMPT|MODULE_UNLOAD|SMP|LOCALVERSION)=' "$OUT_DIR/.config"
RELEASE=$(kbuild -s kernelrelease)
echo "kernelrelease: $RELEASE"
[ "$RELEASE" = "$EXPECTED_RELEASE" ] || {
  echo "kernelrelease mismatch: got $RELEASE want $EXPECTED_RELEASE" >&2; exit 1; }
kbuild -j"$JOBS" modules_prepare >/dev/null

STOCK_SYMVERS="$REPO_ROOT/devices/honor-x9a/honor-x9a-5.4.274-qgki-Module.symvers"
SKIP_GENKSYMS=0
if [ -f "$STOCK_SYMVERS" ] && [ "${USE_GENKSYMS_SYMVERS:-0}" != "1" ]; then
  echo "== [5/6] Module.symvers (stock 7.1.0.337 vmlinux __kcrctab) =="
  awk -F'\t' '$2=="module_layout" {print}' "$STOCK_SYMVERS"
  cp "$STOCK_SYMVERS" "$OUT_DIR/Module.symvers"
  cp "$STOCK_SYMVERS" "$WORKDIR/honor-x9a-$TARGET-Module.symvers"
  SKIP_GENKSYMS=1
fi
if [ "$SKIP_GENKSYMS" = "0" ]; then
echo "== [5/6] built-in objects -> Module.symvers (genksyms CRCs, fallback) =="
# No vmlinux_prereq target in this tree and the full ThinLTO vmlinux link
# does not fit in small CI/dev memory. Compile exactly the vmlinux deps
# (built-in archives) and reconstruct Module.symvers from the per-object
# .symversions genksyms output. Conflicting CRCs are a hard failure.
# `descend` builds every vmlinux directory's built-in archive without
# the final link. (Passing the archive list as parallel targets races:
# subdir archives are not built yet when the parent archive is packed.)
kbuild -j"$JOBS" descend >/dev/null
python3 - "$OUT_DIR" "$TOOLCHAIN_DIR/bin/llvm-nm" <<'PYEOF'
import pathlib, re, subprocess, sys
out = pathlib.Path(sys.argv[1])
llvm_nm = sys.argv[2]
crcs, conflicts = {}, []
def add(sym, crc):
    crc = crc.lower()
    if sym in crcs and crcs[sym] != crc:
        conflicts.append((sym, crcs[sym], crc))
    crcs[sym] = crc
# genksyms .symversions (C exports)
for f in out.rglob("*.symversions"):
    for line in f.read_text(errors="ignore").splitlines():
        m = re.match(r"__crc_(\S+)\s*=\s*(0x[0-9a-fA-F]+);", line.strip())
        if m:
            add(m.group(1), m.group(2))
# __crc_* absolute symbols in built-in archives (asm exports such as
# memcpy/__arch_copy_from_user/kimage_vaddr have no .symversions entry)
archives = [str(p) for p in out.rglob("built-in.a")] + \
           [str(p) for p in out.rglob("lib.a")] + \
           [str(p) for p in [out/"arch/arm64/kernel/head.o"] if p.exists()]
if archives:
    res = subprocess.run([llvm_nm, "-A"] + archives, capture_output=True, text=True)
    for line in res.stdout.splitlines():
        m = re.search(r"\b([0-9a-fA-F]{8,16}) A __crc_(\S+)$", line.strip())
        if m:
            add(m.group(2), "0x" + m.group(1)[-8:])
if conflicts:
    print(f"::error::conflicting CRCs: {conflicts[:10]}")
    print("conflicting CRCs:", conflicts[:10], file=sys.stderr)
    sys.exit(1)
# 5.4 modpost expects a 5th namespace field; kernel_read & friends live
# in ANDROID_GKI_VFS_EXPORT_ONLY on Motorola vendor trees.
NS = {"dentry_open","kern_path","kernel_read","kernel_write","vfs_create",
      "vfs_fallocate","vfs_getattr","vfs_getxattr","vfs_link","vfs_listxattr",
      "vfs_mkdir","vfs_rename","vfs_rmdir","vfs_setxattr","vfs_unlink"}
# Export type is not recorded by genksyms; the module is GPL-licensed so
# EXPORT_SYMBOL_GPL is the safe superset for modpost (the kernel enforces
# the real export type at load time regardless).
with open(out / "Module.symvers", "w") as fh:
    for sym in sorted(crcs):
        ns = "ANDROID_GKI_VFS_EXPORT_ONLY" if sym in NS else ""
        fh.write(f"{crcs[sym]}\t{sym}\tvmlinux\tEXPORT_SYMBOL_GPL\t{ns}\n")
print(f"Module.symvers: {len(crcs)} symbols, module_layout={crcs.get('module_layout')}")
PYEOF
fi

echo "== [6/6] KernelPatch LKM =="
kbuild -j"$JOBS" M="$KP_DIR/lkm" CONFIG_KP_LKM=m CONFIG_KP_54_COMPAT=y modules
KO="$KP_DIR/lkm/kernelpatch.ko"
ls -la "$KO"
sha256sum "$KO"
"$TOOLCHAIN_DIR/bin/llvm-readelf" -p .modinfo "$KO" | grep -E 'vermagic|version='
echo "undefined symbols:"
"$TOOLCHAIN_DIR/bin/llvm-nm" -u "$KO" | tee "$WORKDIR/undefined-$TARGET.txt" | wc -l
cp "$KO" "$WORKDIR/honor-x9a-$TARGET-kernelpatch.ko"
cp "$OUT_DIR/Module.symvers" "$WORKDIR/honor-x9a-$TARGET-Module.symvers"
echo "done: $WORKDIR/honor-x9a-$TARGET-kernelpatch.ko"
