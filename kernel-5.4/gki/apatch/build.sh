#!/usr/bin/env bash
# Reproducible build: KernelPatch LKM for the Android 5.4 GKI kernel
# (android12-5.4 branch of kernel/common), NOT a vendor QGKI kernel.
#
# Target: kernelrelease 5.4.302-android12-9-g250657e3e4fa
#   kernel/common android12-5.4 head
#   250657e3e4fa0189d0ebf710093551ba4a1ea9c1 (Makefile 5.4.302,
#   KMI 5.4-android12-9, KMI_GENERATION=9 in build.config.common),
#   gki_defconfig only, LOCALVERSION=-android12-9-g250657e3e4fa.
#   module_layout CRC 0x2f279e7b per android/abi_gki_aarch64.xml.
#
# Applicability limit: this .ko matches a GKI kernel built with
# exactly this release string. Factory device GKI kernels carry
# -<count>-g<hash>-ab<buildid> suffixes and will NOT match vermagic.
# It is not applicable to this repo's QGKI vendor devices (Moto,
# HONOR, Sony, HUAWEI, Xiaomi), whose kernels/configs/CRCs differ.
# android11-5.4 is a different KMI (module_layout 0x1e5b7ab7) and
# would be a separate future target; there is no android13-5.4.
#
# Toolchain: clang r416183b (12.0.5), the pin in the kernel tree's
# build.config.common (CLANG_PREBUILT_BIN=prebuilts-master/clang/
# host/linux-x86/clang-r416183b/bin). Downloaded as a googlesource
# +archive tarball from platform/prebuilts/clang/host/linux-x86 at
# the android12-release head commit below (resolved via git
# ls-remote 2026-12-21; that tree contains clang-r416183b/);
# the extracted compiler version string is verified below.
#
# KMI trimming: the GKI build config defaults TRIM_NONLISTED_KMI=1,
# so a real GKI kernel only exports the symbols in
# android/abi_gki_aarch64*. This build reconstructs Module.symvers
# from all built-in genksyms CRCs (like the other 5.4 targets), so
# linking can succeed for symbols a trimmed GKI kernel would not
# export; step [6/6] therefore reports any undefined symbol that is
# absent from the union of the in-tree abi lists. Such a symbol
# would fail to load on a real trimmed GKI kernel even though the
# .ko links here.
#
# Usage: bash build.sh
# Env overrides: WORKDIR, JOBS, KERNEL_SRC, TOOLCHAIN_DIR, KP_DIR
set -eux
trap 'echo "::error file=build.sh,line=$LINENO::build.sh failed: $BASH_COMMAND"' ERR

APATCH_DIR=$(cd "$(dirname "$0")" && pwd)
PATCHES_DIR="$APATCH_DIR/patches"
WORKDIR=${WORKDIR:-"$APATCH_DIR/.work"}
JOBS=${JOBS:-3}

KP_REPO=https://github.com/bmax121/KernelPatch.git
KP_PIN=d4c88d6   # 0.13.9-19, same pin as the other targets
KERNEL_REPO=https://android.googlesource.com/kernel/common
KERNEL_COMMIT=250657e3e4fa0189d0ebf710093551ba4a1ea9c1
KERNEL_BRANCH=android12-5.4
LOCALVERSION_SUFFIX="-android12-9-g250657e3e4fa"
EXPECTED_RELEASE="5.4.302-android12-9-g250657e3e4fa"
KO_NAME="gki-5.4.302-android12-9-kernelpatch.ko"
CLANG_URL=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/3f17560d9bd078537f29294c2bcf80b591821a09/clang-r416183b.tar.gz
# Note: googlesource +archive tarballs are generated on the fly, so their
# sha256 is not stable across downloads; verify the extracted compiler
# version string instead (below).

mkdir -p "$WORKDIR"
export LOCALVERSION=
TOOLCHAIN_DIR=${TOOLCHAIN_DIR:-"$WORKDIR/clang-r416183b"}
KERNEL_SRC=${KERNEL_SRC:-"$WORKDIR/kernel-gki-5.4"}
KP_DIR=${KP_DIR:-"$WORKDIR/KernelPatch"}
OUT_DIR="$WORKDIR/out-gki-5.4"

echo "== [1/6] toolchain clang r416183b =="
if [ ! -x "$TOOLCHAIN_DIR/bin/clang" ]; then
  curl -fL --retry 5 --retry-delay 3 --retry-all-errors "$CLANG_URL" -o "$WORKDIR/clang-r416183b.tar.gz"
  mkdir -p "$TOOLCHAIN_DIR"
  tar -xzf "$WORKDIR/clang-r416183b.tar.gz" -C "$TOOLCHAIN_DIR"
fi
"$TOOLCHAIN_DIR/bin/clang" --version | head -1
"$TOOLCHAIN_DIR/bin/clang" --version | head -1 | grep -q 'based on r416183b' || {
  echo "unexpected clang version (want based on r416183b)" >&2; exit 1; }
"$TOOLCHAIN_DIR/bin/clang" --version | head -1 | grep -q 'clang version 12.0.5' || {
  echo "unexpected clang version (want 12.0.5)" >&2; exit 1; }
export PATH="$TOOLCHAIN_DIR/bin:$PATH"

echo "== [2/6] kernel source ($KERNEL_REPO $KERNEL_BRANCH) =="
if [ ! -d "$KERNEL_SRC/.git" ] && [ ! -f "$KERNEL_SRC/Makefile" ]; then
  mkdir -p "$KERNEL_SRC"
  git -C "$KERNEL_SRC" init -q
  git -C "$KERNEL_SRC" remote add origin "$KERNEL_REPO" 2>/dev/null || true
  git -C "$KERNEL_SRC" fetch -q --depth 1 origin "$KERNEL_COMMIT"
  git -C "$KERNEL_SRC" checkout -q FETCH_HEAD
fi
git -C "$KERNEL_SRC" log --oneline -1 2>/dev/null || true
head -4 "$KERNEL_SRC/Makefile" | grep -E 'VERSION|PATCHLEVEL|SUBLEVEL'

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
  git apply --check "$p"
  git apply "$p"
done

CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
kbuild() {
  make -C "$KERNEL_SRC" O="$OUT_DIR" LLVM=1 LLVM_IAS=1 ARCH=arm64 \
    CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm OBJCOPY=llvm-objcopy \
    OBJDUMP=llvm-objdump READELF=llvm-readelf STRIP=llvm-strip \
    CROSS_COMPILE="$CROSS_COMPILE" CLANG_TRIPLE=aarch64-linux-gnu- \
    HOSTCC=gcc LOCALVERSION= "$@"
}

echo "== [4/6] config (gki_defconfig only + LOCALVERSION) =="
mkdir -p "$OUT_DIR"
kbuild gki_defconfig >/dev/null
# gki_defconfig has no LOCALVERSION line; add the suffix so
# kernelrelease is 5.4.302-android12-9-g250657e3e4fa.
sed -i "s/^CONFIG_LOCALVERSION=.*/CONFIG_LOCALVERSION=\"$LOCALVERSION_SUFFIX\"/; s/^CONFIG_LOCALVERSION_AUTO=y/# CONFIG_LOCALVERSION_AUTO is not set/" "$OUT_DIR/.config"
grep -q '^CONFIG_LOCALVERSION=' "$OUT_DIR/.config" || echo "CONFIG_LOCALVERSION=\"$LOCALVERSION_SUFFIX\"" >> "$OUT_DIR/.config"
grep -q 'CONFIG_LOCALVERSION_AUTO' "$OUT_DIR/.config" || echo "# CONFIG_LOCALVERSION_AUTO is not set" >> "$OUT_DIR/.config"
# gki_defconfig enables UAPI_HEADER_TEST; its host hdrtest compiles
# UAPI headers against host libc headers and fails on modern glibc
# (bits/wordsize.h not found, same failure the Sony lahaina QGKI
# target hit). It does not affect module ABI or struct module
# layout, so disable it for the module build; the effective config
# records this deviation from pure gki_defconfig.
sed -i 's/^CONFIG_UAPI_HEADER_TEST=y/# CONFIG_UAPI_HEADER_TEST is not set/' "$OUT_DIR/.config"
kbuild olddefconfig >/dev/null
kbuild syncconfig >/dev/null
cp "$OUT_DIR/.config" "$WORKDIR/gki-5.4.302-android12-9-effective-config"
grep -E '^CONFIG_(CFI_CLANG|LTO_CLANG|THINLTO|SHADOW_CALL_STACK|MODVERSIONS|KPROBES|PREEMPT|MODULE_UNLOAD|SMP|LOCALVERSION)=' "$OUT_DIR/.config" || true
for cfg in CFI_CLANG LTO_CLANG SHADOW_CALL_STACK MODVERSIONS KPROBES MODULE_UNLOAD PREEMPT; do
  grep -q "^CONFIG_${cfg}=y" "$OUT_DIR/.config" || {
    echo "key config CONFIG_${cfg}=y did not survive olddefconfig" >&2; exit 1; }
done
RELEASE=$(kbuild -s kernelrelease)
echo "kernelrelease: $RELEASE"
[ "$RELEASE" = "$EXPECTED_RELEASE" ] || {
  echo "kernelrelease mismatch: got $RELEASE want $EXPECTED_RELEASE" >&2; exit 1; }
kbuild -j"$JOBS" modules_prepare >/dev/null

echo "== [5/6] built-in objects -> Module.symvers (genksyms CRCs) =="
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
for f in out.rglob("*.symversions"):
    for line in f.read_text(errors="ignore").splitlines():
        m = re.match(r"__crc_(\S+)\s*=\s*(0x[0-9a-fA-F]+);", line.strip())
        if m:
            add(m.group(1), m.group(2))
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
NS = {"dentry_open","kern_path","kernel_read","kernel_write","vfs_create",
      "vfs_fallocate","vfs_getattr","vfs_getxattr","vfs_link","vfs_listxattr",
      "vfs_mkdir","vfs_rename","vfs_rmdir","vfs_setxattr","vfs_unlink"}
with open(out / "Module.symvers", "w") as fh:
    for sym in sorted(crcs):
        ns = "ANDROID_GKI_VFS_EXPORT_ONLY" if sym in NS else ""
        fh.write(f"{crcs[sym]}\t{sym}\tvmlinux\tEXPORT_SYMBOL_GPL\t{ns}\n")
print(f"Module.symvers: {len(crcs)} symbols, module_layout={crcs.get('module_layout')}")
PYEOF

echo "== [6/6] KernelPatch LKM =="
kbuild -j"$JOBS" M="$KP_DIR/lkm" CONFIG_KP_LKM=m CONFIG_KP_54_COMPAT=y modules
KO="$KP_DIR/lkm/kernelpatch.ko"
ls -la "$KO"
sha256sum "$KO"
"$TOOLCHAIN_DIR/bin/llvm-readelf" -p .modinfo "$KO" | grep -E 'vermagic|version='
echo "undefined symbols:"
"$TOOLCHAIN_DIR/bin/llvm-nm" -u "$KO" | tee "$WORKDIR/undefined-gki-5.4.txt" | wc -l
# KMI trimming check: undefined symbols absent from the union of the
# in-tree android/abi_gki_aarch64* symbol lists would be trimmed
# from a real GKI kernel (TRIM_NONLISTED_KMI=1) and fail to load,
# even though this build links via the reconstructed symvers.
python3 - "$KERNEL_SRC" "$WORKDIR/undefined-gki-5.4.txt" <<'PYEOF'
import pathlib, re, sys
src = pathlib.Path(sys.argv[1])
undef = []
for line in pathlib.Path(sys.argv[2]).read_text().splitlines():
    parts = line.split()
    if parts:
        undef.append(parts[-1])
abi = set()
for f in sorted((src / "android").glob("abi_gki_aarch64*")):
    if f.suffix in (".xml", ".stg"):
        continue
    for line in f.read_text(errors="ignore").splitlines():
        line = line.strip()
        if line and not line.startswith(("#", "[")):
            abi.add(line.split()[0])
print(f"KMI abi symbol lists: {len(abi)} symbols in union")
missing = [s for s in undef if s not in abi]
if missing:
    print(f"::warning::{len(missing)} undefined symbol(s) NOT in KMI abi lists "
          f"(trimmed on real GKI, load would fail): {missing}")
else:
    print("all undefined symbols are in the KMI abi lists")
PYEOF
cp "$KO" "$WORKDIR/$KO_NAME"
cp "$OUT_DIR/Module.symvers" "$WORKDIR/gki-5.4.302-android12-9-Module.symvers"
echo "done: $WORKDIR/$KO_NAME"
