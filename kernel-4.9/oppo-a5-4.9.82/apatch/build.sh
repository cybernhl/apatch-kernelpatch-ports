#!/usr/bin/env bash
# Standalone build script for OPPO A5 4.9 KernelPatch LKM
set -eu

APATCH_DIR=$(cd "$(dirname "$0")" && pwd)
KP_DIR="$APATCH_DIR/KernelPatch"
PATCHES_DIR="$APATCH_DIR/patches"

echo "== Applying KernelPatch 4.9 compatibility patches =="
if [ -d "$KP_DIR" ]; then
    cd "$KP_DIR"
    git checkout -f d4c88d6 2>/dev/null || true
    git apply "$PATCHES_DIR/0001-kp49-device-compat.patch" 2>/dev/null || echo "Patch 0001 already applied or conflicting"
    git apply "$PATCHES_DIR/0002-kp49-argv-semantics.patch" 2>/dev/null || echo "Patch 0002 already applied or conflicting"

    # Prune kpm/ objects for Kernel 4.9 build (as documented in KPATCH_LKM_4.9_BUILD_ESTIMATE_2026-11-06.md §6.3)
    sed -i 's/kpm\/module.o/ /g' lkm/Kbuild
    sed -i 's/kpm\/relo.o/ /g' lkm/Kbuild
    sed -i 's/kpm\/insn.o/ /g' lkm/Kbuild
    sed -i 's/kpm\/symbols.o/ /g' lkm/Kbuild
    sed -i 's/kpm\/kpm.o/ /g' lkm/Kbuild
fi

echo "== Build instructions =="
echo "Run: make -C <KDIR> M=$KP_DIR/lkm CONFIG_KP_LKM=m CONFIG_KP_49_COMPAT=y ARCH=arm64 modules"
