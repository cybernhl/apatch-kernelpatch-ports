#!/usr/bin/env bash
# Reproducible build: KernelPatch LKM for Sony Xperia 5.4-qgki targets.
#
# Targets (TARGET env, required):
#   xperia-5-iii  Sony Xperia 5 III (SOG05, pdx214, SM8350 lahaina)
#                 kernel 5.4.210-qgki-g55a0c74ba38a, Android 13 stock
#   xperia-10-v   Sony Xperia 10 V (SO-52D, pdx235, SM6375 holi)
#                 kernel 5.4.295-qgki-g1da550e1d37c
#
# Device kernel commits 55a0c74ba38a / 1da550e1d37c are NOT in any
# public tree we could locate (fetch from sonyxperiadev/kernel fails),
# and no device config dump exists yet. Substitutes are the closest
# published same-SUBLEVEL Android vendor trees (see per-target vars
# below) with the QGKI config the release string implies:
# gki_defconfig + vendor/<platform>_GKI.config +
# vendor/<platform>_QGKI.config merged (the QGKI fragment itself sets
# CONFIG_LOCALVERSION="-qgki"), LOCALVERSION overridden so
# kernelrelease matches the device character-for-character.
# CRCs are genksyms values from these substitute trees/configs and are
# UNPROVEN against the real Sony kernels until Sit provides
# /proc/config.gz, stock modules or a boot.img, or the module loads.
# Toolchain: clang r383902b1 (same pin as Moto G34/HONOR; Sony's exact
# compiler is unknown without /proc/version).
#
# Usage: TARGET=xperia-5-iii bash build.sh
# Env overrides: WORKDIR, JOBS, KERNEL_SRC, TOOLCHAIN_DIR, KP_DIR
set -eux
trap 'echo "::error file=build.sh,line=$LINENO::build.sh failed: $BASH_COMMAND"' ERR

APATCH_DIR=$(cd "$(dirname "$0")" && pwd)
PATCHES_DIR="$APATCH_DIR/patches"
TARGET=${TARGET:?set TARGET=xperia-5-iii or xperia-10-v}
WORKDIR=${WORKDIR:-"$APATCH_DIR/.work-$TARGET"}
JOBS=${JOBS:-3}

KP_REPO=https://github.com/bmax121/KernelPatch.git
KP_PIN=d4c88d6   # 0.13.9-19, same pin as the other targets
CLANG_URL=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/e532342f30eadb954c96d19ca6a0edf89a5c65bc/clang-r383902b1.tar.gz
# Note: googlesource +archive tarballs are generated on the fly, so their
# sha256 is not stable across downloads; verify the extracted compiler
# version string instead (below).

case "$TARGET" in
  xperia-5-iii)
    # Sony official Open Devices kernel tree, branch aosp/LA.UM.9.16.r1
    # is exactly 5.4.210 (Sagami/lahaina). Stock commit 55a0c74ba38a
    # itself is not published there.
    KERNEL_REPO=https://github.com/sonyxperiadev/kernel.git
    KERNEL_COMMIT=775d4ad9848086439b59acc12d87a20f269c6663
    KERNEL_BRANCH=aosp/LA.UM.9.16.r1
    PLATFORM=lahaina
    LOCALVERSION_SUFFIX="-qgki-g55a0c74ba38a"
    EXPECTED_RELEASE="5.4.210-qgki-g55a0c74ba38a"
    KO_NAME="sony-xperia-5-iii-5.4.210-qgki-kernelpatch.ko"
    ;;
  xperia-10-v)
    # LineageOS Sony SM6375 (holi) kernel tree, qcom/lineage-20 side
    # branch ancestor of lineage-22.2 at exactly 5.4.295 with holi
    # GKI/QGKI fragments (ASB-2025-08 merge). Stock commit
    # 1da550e1d37c itself is not published.
    KERNEL_REPO=https://github.com/LineageOS/android_kernel_sony_sm6375.git
    KERNEL_COMMIT=2b9e22c70c074f2a279fecba70d3a3f8825ec759
    KERNEL_BRANCH=lineage-22.2
    PLATFORM=holi
    LOCALVERSION_SUFFIX="-qgki-g1da550e1d37c"
    EXPECTED_RELEASE="5.4.295-qgki-g1da550e1d37c"
    KO_NAME="sony-xperia-10-v-5.4.295-qgki-kernelpatch.ko"
    ;;
  *) echo "unknown TARGET: $TARGET" >&2; exit 1 ;;
esac

mkdir -p "$WORKDIR"
export LOCALVERSION=
TOOLCHAIN_DIR=${TOOLCHAIN_DIR:-"$WORKDIR/clang-r383902b1"}
KERNEL_SRC=${KERNEL_SRC:-"$WORKDIR/kernel-$TARGET"}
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

echo "== [2/6] kernel source ($KERNEL_REPO $KERNEL_BRANCH) =="
if [ ! -d "$KERNEL_SRC/.git" ] && [ ! -f "$KERNEL_SRC/Makefile" ]; then
  mkdir -p "$KERNEL_SRC"
  git -C "$KERNEL_SRC" init -q
  git -C "$KERNEL_SRC" remote add origin "$KERNEL_REPO" 2>/dev/null || true
  if [ -n "$KERNEL_COMMIT" ]; then
    git -C "$KERNEL_SRC" fetch -q --depth 1 origin "$KERNEL_COMMIT"
  else
    git -C "$KERNEL_SRC" fetch -q --depth 1 origin "$KERNEL_BRANCH"
  fi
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

echo "== [4/6] config (gki_defconfig + ${PLATFORM}_GKI + ${PLATFORM}_QGKI) =="
mkdir -p "$OUT_DIR"
ARCH=arm64 "$KERNEL_SRC/scripts/kconfig/merge_config.sh" -m -O "$OUT_DIR" \
  "$KERNEL_SRC/arch/arm64/configs/gki_defconfig" \
  "$KERNEL_SRC/arch/arm64/configs/vendor/${PLATFORM}_GKI.config" \
  "$KERNEL_SRC/arch/arm64/configs/vendor/${PLATFORM}_QGKI.config" >/dev/null
sed -i "s/^CONFIG_LOCALVERSION=.*/CONFIG_LOCALVERSION=\"$LOCALVERSION_SUFFIX\"/; s/^CONFIG_LOCALVERSION_AUTO=y/# CONFIG_LOCALVERSION_AUTO is not set/" "$OUT_DIR/.config"
grep -q '^CONFIG_LOCALVERSION=' "$OUT_DIR/.config" || echo "CONFIG_LOCALVERSION=\"$LOCALVERSION_SUFFIX\"" >> "$OUT_DIR/.config"
grep -q 'CONFIG_LOCALVERSION_AUTO' "$OUT_DIR/.config" || echo "# CONFIG_LOCALVERSION_AUTO is not set" >> "$OUT_DIR/.config"
# lahaina_QGKI enables UAPI_HEADER_TEST; its host hdrtest compiles UAPI
# headers against host libc headers and fails on modern glibc
# (sockaddr_storage redefinition). It does not affect module ABI or
# struct module layout (Moto/HONOR QGKI configs have it off), so
# disable it for the module build; effective config records this.
sed -i 's/^CONFIG_UAPI_HEADER_TEST=y/# CONFIG_UAPI_HEADER_TEST is not set/' "$OUT_DIR/.config"
kbuild olddefconfig >/dev/null
kbuild syncconfig >/dev/null
cp "$OUT_DIR/.config" "$WORKDIR/sony-$TARGET-effective-config"
grep -E '^CONFIG_(CFI_CLANG|LTO_CLANG|SHADOW_CALL_STACK|MODVERSIONS|KPROBES|PREEMPT|MODULE_UNLOAD|SMP|LOCALVERSION)=' "$OUT_DIR/.config" || true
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
"$TOOLCHAIN_DIR/bin/llvm-nm" -u "$KO" | tee "$WORKDIR/undefined-$TARGET.txt" | wc -l
cp "$KO" "$WORKDIR/$KO_NAME"
cp "$OUT_DIR/Module.symvers" "$WORKDIR/sony-$TARGET-Module.symvers"
echo "done: $WORKDIR/$KO_NAME"
