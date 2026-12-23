#!/usr/bin/env bash
# Reproducible build: KernelPatch LKM for Moto G34 (fogos) kernel 5.4.
#
# Targets (TARGET env, default 5.4.274-moto-00501):
#   5.4.274-moto-00501  5.4.274-moto-00501-g81277149b75b  (U1UGS34.23-82-4-6, primary)
#   5.4.254-moto-00509  5.4.254-moto-00509-g37ced30109f0  (U1UGS34.23-82-4-5)
#   5.4.254-moto-00513  5.4.254-moto-00513-g0ce9abe20871  (boot.img kernel)
#   5.4.249-moto-00499  5.4.249-moto-00499-gf626da1d0f69  (boot.img kernel, 2026-12-21)
#   5.4.295-moto-17303  5.4.295-moto-17303-g0a798237fb53  (Android 15 V1UGS35H.75-14-3-12, 2026-12-23)
# Legacy aliases 5.4.274 / 5.4.254 map to the 00501 / 00509 variants.
# The 00513 variant shares the 00509 substitute tree and config; only
# LOCALVERSION (hence kernelrelease/vermagic) differs. Its boot.img
# kernel __kcrctab matches this build's 62 CRCs 62/62 (see ../README.md).
#
# The exact device kernel commits (g81277149b75b / g37ced30109f0) are not
# published in MotorolaMobilityLLC/kernel-msm (GitHub API: 422 for both,
# no 82-4-5/82-4-6 branch or tag). We therefore build against the closest
# published same-SUBLEVEL android-14 holi tree, the device's own dumped
# config (devices/moto-g34/fogos-5.4.274-config) and the device's exact
# clang (r383902b1), with LOCALVERSION overridden so kernelrelease matches
# the device character-for-character. Symbol CRCs come from genksyms over
# the built-in objects of that tree; whether they match the device's
# unpublished lineage can only be proven by loading on the device.
#
# Usage:
#   bash build.sh                              # build 5.4.274-moto-00501
#   TARGET=5.4.254-moto-00513 bash build.sh    # build 00513 variant
# Env overrides: WORKDIR, JOBS, KERNEL_SRC, TOOLCHAIN_DIR, KP_DIR
set -eux
trap 'echo "::error file=build.sh,line=$LINENO::build.sh failed: $BASH_COMMAND"' ERR

APATCH_DIR=$(cd "$(dirname "$0")" && pwd)
REPO_ROOT=$(cd "$APATCH_DIR/../../../.." && pwd)
PATCHES_DIR="$APATCH_DIR/patches"
TARGET=${TARGET:-5.4.274-moto-00501}
case "$TARGET" in
  5.4.274) TARGET=5.4.274-moto-00501 ;;
  5.4.254) TARGET=5.4.254-moto-00509 ;;
esac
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

case "$TARGET" in
  5.4.274-moto-00501)
    KERNEL_COMMIT=e76be71acd1874090dd2c4ff0cc6d2c39c13fc56
    KERNEL_BRANCH=android-14-release-u1ufns34.41-98-3-11
    LOCALVERSION_SUFFIX="-moto-00501-g81277149b75b"
    EXPECTED_RELEASE="5.4.274-moto-00501-g81277149b75b"
    ;;
  5.4.254-moto-00509|5.4.254-moto-00513)
    # Closest published 5.4.254 android-14 holi branch head; filled in
    # below if KERNEL_COMMIT is not preset. Same patches, same dumped
    # config (no 5.4.254 config dump exists), LOCALVERSION overridden.
    # 00513 reuses this tree/config; only the release string differs.
    KERNEL_COMMIT=${KERNEL_COMMIT:-3f16e8ceb230d7932edd4a4b83585586eb1ea57c}
    KERNEL_BRANCH=${KERNEL_BRANCH:-android-14-release-u1tcs34.22-64-6-1}
    if [ "$TARGET" = "5.4.254-moto-00513" ]; then
      LOCALVERSION_SUFFIX="-moto-00513-g0ce9abe20871"
      EXPECTED_RELEASE="5.4.254-moto-00513-g0ce9abe20871"
    else
      LOCALVERSION_SUFFIX="-moto-00509-g37ced30109f0"
      EXPECTED_RELEASE="5.4.254-moto-00509-g37ced30109f0"
    fi
    ;;
  5.4.249-moto-00499)
    # Device boot.img supplied 2026-12-21: IKCONFIG and full __kcrctab
    # Module.symvers extracted (devices/moto-g34/). Closest published
    # same-SUBLEVEL tree: android-14-release-u1ug34.23-28-2 head
    # (Makefile SUBLEVEL=249). Config is this variant's own IKCONFIG.
    KERNEL_COMMIT=${KERNEL_COMMIT:-8025c1ef4ac12620b5b9aa63c086b2b21a4dd5ca}
    KERNEL_BRANCH=${KERNEL_BRANCH:-android-14-release-u1ug34.23-28-2}
    LOCALVERSION_SUFFIX="-moto-00499-gf626da1d0f69"
    EXPECTED_RELEASE="5.4.249-moto-00499-gf626da1d0f69"
    CONFIG_SRC_OVERRIDE="$REPO_ROOT/devices/moto-g34/fogos-5.4.249-moto-00499-gf626da1d0f69-config"
    ;;
  5.4.295-moto-17303)
    # Android 15 device-info (collector app, basic) supplied 2026-12-23:
    # fingerprint V1UGS35H.75-14-3-12, no stock ko contents (271 listed
    # under 5.4-gki/, SELinux-denied; that batch is GKI-config and must
    # not be applied), CRCs unproven. Tree is the published branch
    # matching the fingerprint build, head SUBLEVEL=295; config is the
    # real device /proc/config.gz dump supplied later the same day
    # (adb staging; clang r383902b1 confirmed in CONFIG_CC_VERSION_TEXT).
    KERNEL_COMMIT=${KERNEL_COMMIT:-36e466ff088754716cb9eb91d7a79a24a61f5284}
    KERNEL_BRANCH=${KERNEL_BRANCH:-android-15-release-v1ugs35h.75-14-3-12}
    LOCALVERSION_SUFFIX="-moto-17303-g0a798237fb53"
    EXPECTED_RELEASE="5.4.295-moto-17303-g0a798237fb53"
    CONFIG_SRC_OVERRIDE="$REPO_ROOT/devices/moto-g34/fogos-5.4.295-moto-17303-g0a798237fb53-config"
    ;;
  *) echo "unknown TARGET=$TARGET (want 5.4.274-moto-00501, 5.4.254-moto-00509, 5.4.254-moto-00513, 5.4.249-moto-00499 or 5.4.295-moto-17303)" >&2; exit 1 ;;
esac

mkdir -p "$WORKDIR"
# setlocalversion appends "+" for a dirty git tree unless LOCALVERSION is
# set (even empty) in the environment; make command-line vars alone do
# not reach its shell check in CI.
export LOCALVERSION=
TOOLCHAIN_DIR=${TOOLCHAIN_DIR:-"$WORKDIR/clang-r383902b1"}
KERNEL_SRC=${KERNEL_SRC:-"$WORKDIR/kernel-msm-$TARGET"}
KP_DIR=${KP_DIR:-"$WORKDIR/KernelPatch"}
OUT_DIR="$WORKDIR/out-$TARGET"
CONFIG_SRC=${CONFIG_SRC_OVERRIDE:-"$REPO_ROOT/devices/moto-g34/fogos-5.4.274-config"}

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

echo "== [4/6] config (device dump, LOCALVERSION override) =="
mkdir -p "$OUT_DIR"
cp "$CONFIG_SRC" "$OUT_DIR/.config"
sed -i "s/^CONFIG_LOCALVERSION=.*/CONFIG_LOCALVERSION=\"$LOCALVERSION_SUFFIX\"/; s/^CONFIG_LOCALVERSION_AUTO=y/# CONFIG_LOCALVERSION_AUTO is not set/" "$OUT_DIR/.config"
kbuild olddefconfig >/dev/null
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

echo "== [6/6] KernelPatch LKM =="
kbuild -j"$JOBS" M="$KP_DIR/lkm" CONFIG_KP_LKM=m CONFIG_KP_54_COMPAT=y modules
KO="$KP_DIR/lkm/kernelpatch.ko"
ls -la "$KO"
sha256sum "$KO"
"$TOOLCHAIN_DIR/bin/llvm-readelf" -p .modinfo "$KO" | grep -E 'vermagic|version='
echo "undefined symbols:"
"$TOOLCHAIN_DIR/bin/llvm-nm" -u "$KO" | tee "$WORKDIR/undefined-$TARGET.txt" | wc -l
cp "$KO" "$WORKDIR/moto-g34-$TARGET-kernelpatch.ko"
echo "done: $WORKDIR/moto-g34-$TARGET-kernelpatch.ko"
