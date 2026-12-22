#!/usr/bin/env bash
# Reproducible build: KernelPatch LKM for HUAWEI P50 Pro (JAD-AL80) kernel 5.4.
#
# Device evidence (Sit, 2026-12-18): JAD-AL80, Snapdragon 888 (SM8350,
# lahaina), HarmonyOS 4.2.0.211 (C00E182R5P7), Android 12 / API 31,
# kernel 5.4.86-qgki-g25655b54fb05-dirty, built 2026-09-21 19:27:15 CST
# with clang r383902b.
#
# No official HUAWEI kernel source for this device/build was found
# (Huawei Open Source Release Center lists no P50 Pro / JAD-AL80 kernel
# package we could locate, and commit 25655b54fb05 is not in any public
# tree we could locate), and no device config dump exists yet.
# Substitute: the closest published same-SUBLEVEL lahaina tree
# (OnePlusOSS android_kernel_oneplus_sm8350, branch
# oneplus/SM8350_S_12.0_9Pro, commit d0af825c, 5.4.86, Android 12) with
# the QGKI config the release string implies: gki_defconfig +
# vendor/lahaina_GKI.config + vendor/lahaina_QGKI.config merged (the
# QGKI fragment itself sets CONFIG_LOCALVERSION="-qgki"), LOCALVERSION
# overridden so kernelrelease matches the device character-for-character,
# including the trailing -dirty.
# Key values from that merge: CFI_CLANG/LTO_CLANG/SHADOW_CALL_STACK/
# MODVERSIONS/KPROBES/PREEMPT/MODULE_UNLOAD all =y (gki_defconfig).
# CRCs are genksyms values from this substitute tree/config and are
# UNPROVEN against the real HUAWEI kernel until Sit provides
# /proc/config.gz, stock modules or a boot.img, or the module loads.
# Toolchain: clang r383902b1 (device reports r383902b).
#
# Usage: bash build.sh
# Env overrides: WORKDIR, JOBS, KERNEL_SRC, TOOLCHAIN_DIR, KP_DIR
set -eux
trap 'echo "::error file=build.sh,line=$LINENO::build.sh failed: $BASH_COMMAND"' ERR

APATCH_DIR=$(cd "$(dirname "$0")" && pwd)
REPO_ROOT=$(cd "$APATCH_DIR/../../../.." && pwd)
PATCHES_DIR="$APATCH_DIR/patches"
TARGET=5.4.86-qgki
WORKDIR=${WORKDIR:-"$APATCH_DIR/.work-$TARGET"}
JOBS=${JOBS:-3}

KP_REPO=https://github.com/bmax121/KernelPatch.git
KP_PIN=d4c88d6   # 0.13.9-19, same pin as the other 5.4 ports in this repo
KERNEL_REPO=https://github.com/OnePlusOSS/android_kernel_oneplus_sm8350.git
# Android clang r383902b1 (6877366), the device compiler. The master
# prebuilts path no longer carries it; pin the prebuilts commit.
CLANG_URL=https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/e532342f30eadb954c96d19ca6a0edf89a5c65bc/clang-r383902b1.tar.gz
# Note: googlesource +archive tarballs are generated on the fly, so their
# sha256 is not stable across downloads; verify the extracted compiler
# version string instead (below).

KERNEL_COMMIT=d0af825cb8846321b92dcab4af223159da93ca41
KERNEL_BRANCH=oneplus/SM8350_S_12.0_9Pro
LOCALVERSION_SUFFIX="-qgki-g25655b54fb05-dirty"
EXPECTED_RELEASE="5.4.86-qgki-g25655b54fb05-dirty"

mkdir -p "$WORKDIR"
# setlocalversion appends "+" for a dirty git tree unless LOCALVERSION is
# set (even empty) in the environment; make command-line vars alone do
# not reach its shell check in CI.
export LOCALVERSION=
TOOLCHAIN_DIR=${TOOLCHAIN_DIR:-"$WORKDIR/clang-r383902b1"}
KERNEL_SRC=${KERNEL_SRC:-"$WORKDIR/kernel-sm8350-$TARGET"}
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
# The OnePlus OSS drop symlinks two vendor directories outside the
# kernel tree (vendor/oplus/... in the full Android tree), which breaks
# Kconfig parsing standalone: drivers/input/oplus_secure_drivers and
# drivers/soc/oplus/midas. Replace each broken symlink with an empty
# Kconfig stub. This only drops the OPLUS_SECURE / OPLUS_FEATURE_MIDAS
# vendor options (OnePlus-specific; the HUAWEI kernel would not carry
# them either) and leaves core/QGKI config untouched.
for d in drivers/input/oplus_secure_drivers drivers/soc/oplus/midas; do
  if [ -L "$KERNEL_SRC/$d" ] && [ ! -e "$KERNEL_SRC/$d" ]; then
    rm "$KERNEL_SRC/$d"
    mkdir -p "$KERNEL_SRC/$d"
    echo "# Stub: upstream symlink target (vendor/oplus) not in OSS drop." > "$KERNEL_SRC/$d/Kconfig"
    echo "stubbed broken symlink $d"
  fi
done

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

echo "== [4/6] config (gki_defconfig + lahaina_GKI + lahaina_QGKI, LOCALVERSION override) =="
mkdir -p "$OUT_DIR"
# merge_config.sh needs the kconfig tools; run modules_prepare first on
# a throwaway defconfig is overkill -- merge_config -m only merges text.
ARCH=arm64 "$KERNEL_SRC/scripts/kconfig/merge_config.sh" -m -O "$OUT_DIR" \
  "$KERNEL_SRC/arch/arm64/configs/gki_defconfig" \
  "$KERNEL_SRC/arch/arm64/configs/vendor/lahaina_GKI.config" \
  "$KERNEL_SRC/arch/arm64/configs/vendor/lahaina_QGKI.config" >/dev/null
sed -i "s/^CONFIG_LOCALVERSION=.*/CONFIG_LOCALVERSION=\"$LOCALVERSION_SUFFIX\"/; s/^CONFIG_LOCALVERSION_AUTO=y/# CONFIG_LOCALVERSION_AUTO is not set/" "$OUT_DIR/.config"
grep -q '^CONFIG_LOCALVERSION=' "$OUT_DIR/.config" || echo "CONFIG_LOCALVERSION=\"$LOCALVERSION_SUFFIX\"" >> "$OUT_DIR/.config"
# LOCALVERSION_AUTO defaults to y and would append -g<tree-commit>;
# the merged fragments do not mention it, so disable explicitly.
grep -q 'CONFIG_LOCALVERSION_AUTO' "$OUT_DIR/.config" || echo "# CONFIG_LOCALVERSION_AUTO is not set" >> "$OUT_DIR/.config"
# gki_defconfig in this 5.4.86 tree sets CONFIG_UAPI_HEADER_TEST=y, but
# the vendor camera uapi header (usr/include/camera/media/cam_custom.h
# via linux/videodev2.h struct timespec) fails hdrtest with this
# toolchain. The header test compiles no kernel code and affects no
# ABI/CRC; disable it so `descend` can build the built-in objects.
sed -i "s/^CONFIG_UAPI_HEADER_TEST=y/# CONFIG_UAPI_HEADER_TEST is not set/" "$OUT_DIR/.config"
# CONFIG_OPLUS_SM8350_CHARGER (OnePlus charger driver, set by the
# lahaina fragments) does not compile standalone: it needs OPLUS
# feature macros injected by the Android vendor build environment
# (oplus_native_features.mk, not in the OSS drop). It is a vendor
# charger driver the HUAWEI kernel would not carry; disable it.
sed -i "s/^CONFIG_OPLUS_SM8350_CHARGER=y/# CONFIG_OPLUS_SM8350_CHARGER is not set/" "$OUT_DIR/.config"
# CONFIG_OPLUS_FEATURE_SLABTRACE_DEBUG likewise cannot build standalone
# (includes ../../../../kernel/msm-5.4/mm/internal.h, i.e. it assumes
# the full Android tree layout). Vendor debug feature; disable it.
sed -i "s/^CONFIG_OPLUS_FEATURE_SLABTRACE_DEBUG=y/# CONFIG_OPLUS_FEATURE_SLABTRACE_DEBUG is not set/" "$OUT_DIR/.config"
kbuild olddefconfig >/dev/null
kbuild syncconfig >/dev/null
cp "$OUT_DIR/.config" "$WORKDIR/huawei-p50-pro-effective-config"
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
# in ANDROID_GKI_VFS_EXPORT_ONLY on this vendor tree (verified in
# fs/read_write.c of the substitute tree).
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
cp "$KO" "$WORKDIR/huawei-p50-pro-$TARGET-kernelpatch.ko"
cp "$OUT_DIR/Module.symvers" "$WORKDIR/huawei-p50-pro-$TARGET-Module.symvers"
echo "done: $WORKDIR/huawei-p50-pro-$TARGET-kernelpatch.ko"
