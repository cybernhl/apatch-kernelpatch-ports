#!/usr/bin/env bash
# Reproducible build: KernelPatch LKM for POCO X5 5G (moonstone) kernel 5.4.
#
# Device evidence (Sit, 2026-12-18): POCO X5 5G (moonstone), SM6375
# (holi), kernel 5.4.191-qgki-gfb167cf72fb4, Android Security Patch
# 2026-10-01.
#
# Xiaomi publishes moonstone kernel source as MiCode/Xiaomi_Kernel_OpenSource
# branch moonstone-s-oss (Android S), whose head 8822527d is exactly
# SUBLEVEL 191 -- the same sublevel as the device kernel. The device
# commit fb167cf72fb4 itself is NOT in that repo (GitHub API: "No commit
# found for SHA: fb167cf72fb4", checked 2026-12-18) and no newer
# moonstone branch exists (only moonstone-s-oss; sunstone-u-oss is
# 5.4.289), so the s-oss head is the closest published same-SUBLEVEL
# holi tree for this device and is used as the substitute. No device
# config dump exists yet.
# Config: the QGKI merge the release string implies -- gki_defconfig +
# vendor/holi_GKI.config + vendor/holi_QGKI.config +
# vendor/moonstone_GKI.config + vendor/moonstone_QGKI.config.
# moonstone_QGKI.config itself sets CONFIG_LOCALVERSION="-qgki" (the
# holi_QGKI fragment sets "-perf" and is overridden by it), matching the
# device release; LOCALVERSION is then overridden so kernelrelease
# matches the device character-for-character. Key values from that
# merge: CFI_CLANG/LTO_CLANG/SHADOW_CALL_STACK/MODVERSIONS/KPROBES/
# PREEMPT/MODULE_UNLOAD all =y (gki_defconfig).
# CRCs are genksyms values from this substitute tree/config and are
# UNPROVEN against the real device kernel (fb167cf72fb4 lineage) until
# Sit provides /proc/config.gz, stock modules or a boot.img, or the
# module loads.
# Toolchain: clang r383902b1 (same pin as Moto G34 / HONOR X9a; the
# moonstone-s-oss build.config.common pins clang-r416183b and the
# device compiler is unknown without /proc/version).
#
# Usage: bash build.sh
# Env overrides: WORKDIR, JOBS, KERNEL_SRC, TOOLCHAIN_DIR, KP_DIR
set -eux
trap 'echo "::error file=build.sh,line=$LINENO::build.sh failed: $BASH_COMMAND"' ERR

APATCH_DIR=$(cd "$(dirname "$0")" && pwd)
REPO_ROOT=$(cd "$APATCH_DIR/../../../.." && pwd)
PATCHES_DIR="$APATCH_DIR/patches"
TARGET=5.4.191-qgki
WORKDIR=${WORKDIR:-"$APATCH_DIR/.work-$TARGET"}
JOBS=${JOBS:-3}

KP_REPO=https://github.com/bmax121/KernelPatch.git
KP_PIN=d4c88d6   # 0.13.9-19, same pin as the OPPO A5 4.9 port
KERNEL_REPO=https://github.com/MiCode/Xiaomi_Kernel_OpenSource.git
# Android clang r383902b1 (6877366), the device compiler. The master
# prebuilts path no longer carries it; pin the prebuilts commit.
CLANG_URL=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/e532342f30eadb954c96d19ca6a0edf89a5c65bc/clang-r383902b1.tar.gz
# Note: googlesource +archive tarballs are generated on the fly, so their
# sha256 is not stable across downloads; verify the extracted compiler
# version string instead (below).

KERNEL_COMMIT=8822527dced9f7f136c8fcc07ff63646d3f2f1b0
KERNEL_BRANCH=moonstone-s-oss
LOCALVERSION_SUFFIX="-qgki-gfb167cf72fb4"
EXPECTED_RELEASE="5.4.191-qgki-gfb167cf72fb4"

mkdir -p "$WORKDIR"
# setlocalversion appends "+" for a dirty git tree unless LOCALVERSION is
# set (even empty) in the environment; make command-line vars alone do
# not reach its shell check in CI.
export LOCALVERSION=
TOOLCHAIN_DIR=${TOOLCHAIN_DIR:-"$WORKDIR/clang-r383902b1"}
KERNEL_SRC=${KERNEL_SRC:-"$WORKDIR/kernel-moonstone-$TARGET"}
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

echo "== [4/6] config (gki_defconfig + holi_GKI + holi_QGKI + moonstone_GKI + moonstone_QGKI, LOCALVERSION override) =="
mkdir -p "$OUT_DIR"
# merge_config.sh needs the kconfig tools; run modules_prepare first on
# a throwaway defconfig is overkill -- merge_config -m only merges text.
ARCH=arm64 "$KERNEL_SRC/scripts/kconfig/merge_config.sh" -m -O "$OUT_DIR" \
  "$KERNEL_SRC/arch/arm64/configs/gki_defconfig" \
  "$KERNEL_SRC/arch/arm64/configs/vendor/holi_GKI.config" \
  "$KERNEL_SRC/arch/arm64/configs/vendor/holi_QGKI.config" \
  "$KERNEL_SRC/arch/arm64/configs/vendor/moonstone_GKI.config" \
  "$KERNEL_SRC/arch/arm64/configs/vendor/moonstone_QGKI.config" >/dev/null
sed -i "s/^CONFIG_LOCALVERSION=.*/CONFIG_LOCALVERSION=\"$LOCALVERSION_SUFFIX\"/; s/^CONFIG_LOCALVERSION_AUTO=y/# CONFIG_LOCALVERSION_AUTO is not set/" "$OUT_DIR/.config"
grep -q '^CONFIG_LOCALVERSION=' "$OUT_DIR/.config" || echo "CONFIG_LOCALVERSION=\"$LOCALVERSION_SUFFIX\"" >> "$OUT_DIR/.config"
# LOCALVERSION_AUTO defaults to y and would append -g<tree-commit>;
# the merged fragments set it to y, so disable explicitly.
grep -q 'CONFIG_LOCALVERSION_AUTO' "$OUT_DIR/.config" || echo "# CONFIG_LOCALVERSION_AUTO is not set" >> "$OUT_DIR/.config"
kbuild olddefconfig >/dev/null
kbuild syncconfig >/dev/null
cp "$OUT_DIR/.config" "$WORKDIR/xiaomi-moonstone-effective-config"
grep -E '^CONFIG_(CFI_CLANG|LTO_CLANG|SHADOW_CALL_STACK|MODVERSIONS|KPROBES|PREEMPT|MODULE_UNLOAD|SMP|LOCALVERSION)=' "$OUT_DIR/.config"
RELEASE=$(kbuild -s kernelrelease)
echo "kernelrelease: $RELEASE"
[ "$RELEASE" = "$EXPECTED_RELEASE" ] || {
  echo "kernelrelease mismatch: got $RELEASE want $EXPECTED_RELEASE" >&2; exit 1; }
kbuild -j"$JOBS" modules_prepare >/dev/null

echo "== [5/6] built-in objects -> Module.symvers (genksyms CRCs) =="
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
# in ANDROID_GKI_VFS_EXPORT_ONLY on this vendor tree.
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

echo "== [6/6] KernelPatch LKM =="
kbuild -j"$JOBS" M="$KP_DIR/lkm" CONFIG_KP_LKM=m CONFIG_KP_54_COMPAT=y modules
KO="$KP_DIR/lkm/kernelpatch.ko"
ls -la "$KO"
sha256sum "$KO"
"$TOOLCHAIN_DIR/bin/llvm-readelf" -p .modinfo "$KO" | grep -E 'vermagic|version='
echo "undefined symbols:"
"$TOOLCHAIN_DIR/bin/llvm-nm" -u "$KO" | tee "$WORKDIR/undefined-$TARGET.txt" | wc -l
cp "$KO" "$WORKDIR/xiaomi-moonstone-$TARGET-kernelpatch.ko"
cp "$OUT_DIR/Module.symvers" "$WORKDIR/xiaomi-moonstone-$TARGET-Module.symvers"
echo "done: $WORKDIR/xiaomi-moonstone-$TARGET-kernelpatch.ko"
