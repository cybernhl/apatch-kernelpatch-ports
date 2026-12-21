#!/usr/bin/env bash
# tools/build-macos.sh — build a KernelPatch .ko on macOS, with the
# known macOS/Kbuild pitfalls auto-detected and worked around.
#
# NOT verified on a real Mac yet (maintainer host is Linux). The
# detection logic is exercised with --dry-run; the build path follows
# docs/build-macos.md. Reports/corrections from a real macOS build
# are welcome.
#
# Usage:
#   tools/build-macos.sh --dry-run                 # detect only
#   tools/build-macos.sh --yes                     # auto brew install
#   TARGET=moto-g34-00501 KERNEL_SRC=~/kernel-msm \
#     CONFIG=devices/moto-g34/fogos-5.4.274-config \
#     SYMVERS=devices/moto-g34/moto-g34-5.4.274-Module.symvers \
#     LKM_SRC=~/KernelPatch/kernel tools/build-macos.sh
#
# Env: TARGET (label only), KERNEL_SRC, CONFIG, SYMVERS, LKM_SRC,
#      CLANG_DIR (existing toolchain; skips download), CLANG_REV
#      (default r383902b), OUT_DIR, WORKDIR, JOBS, LOCALVERSION.
# Flags: --dry-run, --yes, --mode descend|symvers (default symvers),
#        --help.
#
# Safety: never sudo, never strips .BTF, dry-run changes nothing.
set -euo pipefail

DRY_RUN=0; ASSUME_YES=0; MODE=symvers
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --yes) ASSUME_YES=1 ;;
    --mode) echo "--mode needs descend|symvers as --mode=..." >&2; exit 2 ;;
    --mode=*) MODE=${arg#--mode=} ;;
    --help|-h) sed -n '2,30p' "$0"; exit 0 ;;
    *) echo "unknown arg: $arg (try --help)" >&2; exit 2 ;;
  esac
done
case "$MODE" in descend|symvers) ;; *) echo "bad --mode=$MODE" >&2; exit 2 ;; esac

say()  { printf '%s\n' "$*"; }
warn() { printf 'WARN: %s\n' "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# ---------- 1. platform detection ----------
OS=$(uname -s); ARCH=$(uname -m)
say "host: $OS $ARCH"
if [ "$OS" != Darwin ]; then
  say "This script is for macOS. On Linux use the per-target build.sh"
  say "(e.g. kernel-5.4/moto/g34/apatch/build.sh) — no host fixes needed."
  [ "$DRY_RUN" = 1 ] && { say "dry-run: detection stopped (not macOS)."; exit 0; }
  exit 1
fi
case "$ARCH" in arm64|x86_64) ;; *) warn "untested arch: $ARCH" ;; esac
# AOSP Darwin clang r383902b is an x86_64 binary (no arm64 host build
# in that era): on Apple Silicon it needs Rosetta 2.
if [ "$ARCH" = arm64 ] && ! arch -x86_64 /usr/bin/true 2>/dev/null; then
  warn "Rosetta 2 not available; the x86_64 Darwin clang will not run."
  warn "Install it with: softwareupdate --install-rosetta --agree-to-license"
fi
# Host tools (modpost etc.) compile with the system cc: needs the
# Xcode Command Line Tools, and kernel scripts need python3/perl.
if ! xcode-select -p >/dev/null 2>&1; then
  warn "Xcode Command Line Tools not found; run: xcode-select --install"
fi
command -v python3 >/dev/null 2>&1 || warn "python3 not found (kernel scripts need it)"
command -v perl >/dev/null 2>&1 || warn "perl not found (host-fix patches use it)"

# ---------- 2. Homebrew + GNU tools ----------
BREW=""
if command -v brew >/dev/null 2>&1; then BREW=$(command -v brew);
elif [ -x /opt/homebrew/bin/brew ]; then BREW=/opt/homebrew/bin/brew;
elif [ -x /usr/local/bin/brew ]; then BREW=/usr/local/bin/brew; fi
[ -n "$BREW" ] && say "brew: $BREW ($("$BREW" --prefix))" || warn "Homebrew not found: https://brew.sh"

# Put brew GNU tools first so they win over BSD userland.
if [ -n "$BREW" ]; then
  BP=$("$BREW" --prefix)
  for d in "$BP/opt/bison/bin" "$BP/opt/flex/bin" "$BP/opt/gnu-sed/libexec/gnubin" \
           "$BP/opt/gnu-make/libexec/gnubin" "$BP/bin"; do
    [ -d "$d" ] && PATH="$d:$PATH"
  done
  export PATH
fi

# tool -> brew formula
check_tool() { # name formula version-cmd...
  local name=$1 formula=$2; shift 2
  if command -v "$name" >/dev/null 2>&1; then
    say "ok: $name -> $(command -v "$name") ($("$@" 2>/dev/null | head -1))"
    return 0
  fi
  say "missing: $name (brew formula: $formula)"
  MISSING+=("$formula")
  return 1
}
MISSING=()
# GNU make: gmake, or make that identifies as GNU
if command -v gmake >/dev/null 2>&1; then MAKE=gmake; say "ok: GNU make -> $(command -v gmake)"
elif make --version 2>/dev/null | head -1 | grep -qi 'GNU Make'; then MAKE=make; say "ok: GNU make -> $(command -v make)"
else MAKE=""; say "missing: GNU make (brew formula: gnu-make)"; MISSING+=(gnu-make); fi
# GNU sed likewise
if command -v gsed >/dev/null 2>&1; then say "ok: GNU sed -> $(command -v gsed)"
elif sed --version 2>/dev/null | head -1 | grep -qi 'GNU sed'; then say "ok: GNU sed -> $(command -v sed)"
else say "missing: GNU sed (brew formula: gnu-sed)"; MISSING+=(gnu-sed); fi
check_tool dtc dtc dtc --version || true
check_tool bc bc bc --version || true
check_tool flex flex flex --version || true
if check_tool bison bison bison --version; then
  BV=$(bison --version | head -1 | grep -oE '[0-9]+\.[0-9]+' | head -1)
  case "$BV" in 3.*|[4-9].*) say "ok: bison $BV >= 3" ;;
    *) warn "bison $BV too old (kernel needs >= 3; stock macOS ships 2.3)"; MISSING+=(bison) ;; esac
fi

if [ "${#MISSING[@]}" -gt 0 ]; then
  # de-duplicate
  MISSING=($(printf '%s\n' "${MISSING[@]}" | sort -u))
  say "missing brew formulae: ${MISSING[*]}"
  if [ "$DRY_RUN" = 1 ]; then say "dry-run: would run: brew install ${MISSING[*]}"
  elif [ -z "$BREW" ]; then die "install Homebrew first, then: brew install ${MISSING[*]}"
  elif [ "$ASSUME_YES" = 1 ]; then "$BREW" install "${MISSING[@]}"
  else
    printf 'Install with brew now? [y/N] '; read -r ans
    case "$ans" in y|Y|yes) "$BREW" install "${MISSING[@]}" ;;
      *) die "install manually: brew install ${MISSING[*]}" ;; esac
  fi
  # re-exec so PATH/tool detection sees the new tools (once only:
  # if detection still reports missing after install, do not loop)
  if [ "$DRY_RUN" = 0 ]; then
    [ -n "${MACOS_BUILD_REEXEC:-}" ] && die "still missing after brew install: ${MISSING[*]}"
    MACOS_BUILD_REEXEC=1 exec "$0" "$@"
  fi
fi
[ -n "${MAKE:-}" ] || MAKE=make

# ---------- 3. case-sensitive filesystem check ----------
WORKDIR=${WORKDIR:-"$PWD/.macos-build"}
check_case() {
  local dir=$1
  mkdir -p "$dir"
  rm -f "$dir/.CaseTest" "$dir/.casetest"
  : > "$dir/.CaseTest"
  if [ -e "$dir/.casetest" ]; then
    warn "$dir is case-INSENSITIVE — kernel trees can break (paths differing only by case)."
    warn "Use a case-sensitive volume, e.g.:"
    warn "  hdiutil create -size 30g -fs 'Case-sensitive APFS' -volname kernel ~/kernel.sparseimage"
    warn "  hdiutil attach ~/kernel.sparseimage   # then put KERNEL_SRC/OUT_DIR under /Volumes/kernel"
    rm -f "$dir/.CaseTest"; return 1
  fi
  rm -f "$dir/.CaseTest"; say "ok: $dir is case-sensitive"; return 0
}
if [ "$DRY_RUN" = 1 ]; then
  # check the filesystem the build would actually use, without
  # creating anything: KERNEL_SRC if given, else the current dir
  check_case "${KERNEL_SRC:-$PWD}" || true
else
  check_case "$WORKDIR" || warn "continuing anyway; expect possible missing-file errors"
  # the kernel tree itself is where case collisions corrupt files
  [ -n "${KERNEL_SRC:-}" ] && { check_case "$KERNEL_SRC" || warn "KERNEL_SRC is case-insensitive; re-checkout on a case-sensitive volume"; }
fi

# ---------- 4. clang toolchain ----------
CLANG_REV=${CLANG_REV:-r383902b}
# Verified 2026-12-21: darwin-x86 prebuilts carry clang-r383902b on
# android11-release (HTTP 200). Note: Linux device builds pin
# r383902b1; the Darwin tree has no b1 — verify the version string
# below and treat any mismatch as a CFI risk.
CLANG_URL="https://android.googlesource.com/platform/prebuilts/clang/host/darwin-x86/+archive/refs/heads/android11-release/clang-${CLANG_REV}.tar.gz"
if [ -n "${CLANG_DIR:-}" ]; then
  say "clang: using CLANG_DIR=$CLANG_DIR"
elif [ "$DRY_RUN" = 1 ]; then
  say "dry-run: would download $CLANG_URL"
  say "         (or set CLANG_DIR to an existing AOSP Darwin clang)"
  CLANG_DIR="$WORKDIR/clang-$CLANG_REV"
else
  CLANG_DIR="$WORKDIR/clang-$CLANG_REV"
  if [ ! -x "$CLANG_DIR/bin/clang" ]; then
    say "downloading Darwin clang $CLANG_REV ..."
    mkdir -p "$CLANG_DIR"
    curl -fL "$CLANG_URL" | tar -xz -C "$CLANG_DIR"
  fi
fi
if [ -x "${CLANG_DIR:-}/bin/clang" ]; then
  say "clang version: $("$CLANG_DIR/bin/clang" --version | head -1)"
  warn "confirm this matches the device kernel compiler (Moto G34: r383902b1 / 11.0.2); CFI hashes are compiler-bound"
fi

if [ "$DRY_RUN" = 1 ]; then
  say "dry-run complete: no changes made."
  say "build inputs needed: KERNEL_SRC CONFIG SYMVERS LKM_SRC (env or edit defaults)"
  exit 0
fi

# ---------- 5. build inputs ----------
: "${KERNEL_SRC:?set KERNEL_SRC to the kernel tree}"
: "${CONFIG:?set CONFIG to the device config (devices/<dev>/...)}"
: "${LKM_SRC:?set LKM_SRC to the KernelPatch LKM source dir}"
[ "$MODE" = symvers ] && : "${SYMVERS:?--mode=symvers needs SYMVERS (devices/<dev>/...Module.symvers)}"
OUT_DIR=${OUT_DIR:-"$WORKDIR/out"}
JOBS=${JOBS:-$(sysctl -n hw.ncpu 2>/dev/null || echo 4)}
# make -C "$KERNEL_SRC" resolves relative M=/O=/-I paths against the
# kernel tree, not the caller's cwd: absolutize everything first.
abspath() { case "$1" in /*) printf '%s\n' "$1" ;; *) printf '%s/%s\n' "$PWD" "$1" ;; esac; }
KERNEL_SRC=$(abspath "$KERNEL_SRC"); CONFIG=$(abspath "$CONFIG")
LKM_SRC=$(abspath "$LKM_SRC"); OUT_DIR=$(abspath "$OUT_DIR")
WORKDIR=$(abspath "$WORKDIR")
[ "$MODE" = symvers ] && SYMVERS=$(abspath "$SYMVERS")
# validate before host fixes mutate the kernel tree
[ -d "$KERNEL_SRC/scripts/mod" ] || die "KERNEL_SRC=$KERNEL_SRC has no scripts/mod (not a kernel tree?)"
[ -f "$CONFIG" ] || die "CONFIG=$CONFIG not found"
[ -d "$LKM_SRC" ] || die "LKM_SRC=$LKM_SRC not found"
[ "$MODE" = symvers ] && { [ -f "$SYMVERS" ] || die "SYMVERS=$SYMVERS not found"; }
mkdir -p "$OUT_DIR" "$WORKDIR/hostinc"

# ---------- 6. host fixes (idempotent) ----------
# 6a. minimal GNU <elf.h> for scripts/mod (types/constants modpost
# and file2alias use; full glibc elf.h is not needed).
if [ ! -f "$WORKDIR/hostinc/elf.h" ]; then
  cat > "$WORKDIR/hostinc/elf.h" <<'EOF'
/* Minimal GNU-style <elf.h> shim for building kernel host tools
 * (scripts/mod) on macOS, which ships no <elf.h>. Only the types
 * and constants those tools use. Public-domain-style definitions
 * from the ELF specification. */
#ifndef _MACOS_HOST_ELF_H
#define _MACOS_HOST_ELF_H
#include <stdint.h>
typedef uint16_t Elf64_Half; typedef uint32_t Elf64_Word;
typedef int32_t  Elf64_Sword; typedef uint64_t Elf64_Xword;
typedef int64_t  Elf64_Sxword; typedef uint64_t Elf64_Addr;
typedef uint64_t Elf64_Off; typedef uint16_t Elf64_Section;
typedef uint16_t Elf64_Versym;
typedef uint16_t Elf32_Half; typedef uint32_t Elf32_Word;
typedef int32_t  Elf32_Sword; typedef uint32_t Elf32_Addr;
typedef uint32_t Elf32_Off; typedef uint16_t Elf32_Section;
typedef uint16_t Elf32_Versym;
#define EI_MAG0 0
#define EI_MAG1 1
#define EI_MAG2 2
#define EI_MAG3 3
#define EI_CLASS 4
#define EI_DATA 5
#define EI_VERSION 6
#define EI_OSABI 7
#define EI_NIDENT 16
#define ELFMAG "\177ELF"
#define SELFMAG 4
#define ELFMAG0 0x7f
#define ELFMAG1 'E'
#define ELFMAG2 'L'
#define ELFMAG3 'F'
#define ELFCLASSNONE 0
#define ELFCLASS32 1
#define ELFCLASS64 2
#define ELFDATA2LSB 1
#define ELFDATA2MSB 2
#define EV_CURRENT 1
#define ET_NONE 0
#define ET_REL 1
#define ET_EXEC 2
#define ET_DYN 3
#define EM_NONE 0
#define EM_SPARC 2
#define EM_386 3
#define EM_MIPS 8
#define EM_PARISC 15
#define EM_PPC 20
#define EM_PPC64 21
#define EM_S390 22
#define EM_ARM 40
#define EM_SH 42
#define EM_SPARCV9 43
#define EM_IA_64 50
#define EM_X86_64 62
#define EM_ARCOMPACT 93
#define EM_XTENSA 94
#define EM_AARCH64 183
#define EM_MICROBLAZE 189
#define EM_ARCV2 195
#define SHN_UNDEF 0
#define SHN_LORESERVE 0xff00
#define SHN_ABS 0xfff1
#define SHN_COMMON 0xfff2
#define SHN_XINDEX 0xffff
#define SHN_HIRESERVE 0xffff
#define SHT_NULL 0
#define SHT_PROGBITS 1
#define SHT_SYMTAB 2
#define SHT_STRTAB 3
#define SHT_RELA 4
#define SHT_NOBITS 8
#define SHT_REL 9
#define SHT_DYNSYM 11
#define SHT_SYMTAB_SHNDX 18
#define SHF_WRITE 0x1
#define SHF_ALLOC 0x2
#define SHF_EXECINSTR 0x4
#define STB_LOCAL 0
#define STB_GLOBAL 1
#define STB_WEAK 2
#define STT_NOTYPE 0
#define STT_OBJECT 1
#define STT_FUNC 2
#define STT_SECTION 3
#define STT_FILE 4
#define STT_COMMON 5
#define STT_GNU_IFUNC 10
#define STT_REGISTER 13
#define R_386_NONE 0
#define R_386_32 1
#define R_386_PC32 2
#define R_SPARC_64 32
#define R_MIPS_NONE 0
#define R_MIPS_32 2
#define R_MIPS_26 4
#define R_MIPS_HI16 5
#define R_MIPS_LO16 6
#define R_MIPS_64 18
#define R_PPC_ADDR32 1
#define R_PPC64_ADDR64 38
#define R_SH_DIR32 1
#define R_ARM_NONE 0
#define R_ARM_PC24 1
#define R_ARM_ABS32 2
#define R_ARM_THM_CALL 10
#define R_ARM_THM_JUMP24 30
#define R_ARM_THM_JUMP19 51
#define R_IA64_IMM64 0x23
#define R_390_64 22
#define R_X86_64_NONE 0
#define R_X86_64_64 1
#define R_AARCH64_NONE 0
#define R_AARCH64_ABS64 257
#define R_AARCH64_CALL26 283
#define ELF64_ST_BIND(i) ((i) >> 4)
#define ELF64_ST_TYPE(i) ((i) & 0xf)
#define ELF64_ST_INFO(b,t) (((b) << 4) + ((t) & 0xf))
#define ELF32_ST_BIND(i) ((i) >> 4)
#define ELF32_ST_TYPE(i) ((i) & 0xf)
#define ELF32_ST_INFO(b,t) (((b) << 4) + ((t) & 0xf))
#define ELF64_R_SYM(i) ((i) >> 32)
#define ELF64_R_TYPE(i) ((i) & 0xffffffff)
#define ELF32_R_SYM(i) ((i) >> 8)
#define ELF32_R_TYPE(i) ((i) & 0xff)
typedef struct { unsigned char e_ident[EI_NIDENT]; Elf64_Half e_type;
  Elf64_Half e_machine; Elf64_Word e_version; Elf64_Addr e_entry;
  Elf64_Off e_phoff; Elf64_Off e_shoff; Elf64_Word e_flags;
  Elf64_Half e_ehsize; Elf64_Half e_phentsize; Elf64_Half e_phnum;
  Elf64_Half e_shentsize; Elf64_Half e_shnum; Elf64_Half e_shstrndx; } Elf64_Ehdr;
typedef struct { Elf64_Word sh_name; Elf64_Word sh_type;
  Elf64_Xword sh_flags; Elf64_Addr sh_addr; Elf64_Off sh_offset;
  Elf64_Xword sh_size; Elf64_Word sh_link; Elf64_Word sh_info;
  Elf64_Xword sh_addralign; Elf64_Xword sh_entsize; } Elf64_Shdr;
typedef struct { Elf64_Word st_name; unsigned char st_info;
  unsigned char st_other; Elf64_Section st_shndx; Elf64_Addr st_value;
  Elf64_Xword st_size; } Elf64_Sym;
typedef struct { Elf64_Addr r_offset; Elf64_Xword r_info;
  Elf64_Sxword r_addend; } Elf64_Rela;
typedef struct { Elf64_Addr r_offset; Elf64_Xword r_info; } Elf64_Rel;
typedef struct { unsigned char e_ident[EI_NIDENT]; Elf32_Half e_type;
  Elf32_Half e_machine; Elf32_Word e_version; Elf32_Addr e_entry;
  Elf32_Off e_phoff; Elf32_Off e_shoff; Elf32_Word e_flags;
  Elf32_Half e_ehsize; Elf32_Half e_phentsize; Elf32_Half e_phnum;
  Elf32_Half e_shentsize; Elf32_Half e_shnum; Elf32_Half e_shstrndx; } Elf32_Ehdr;
typedef struct { Elf32_Word sh_name; Elf32_Word sh_type;
  Elf32_Word sh_flags; Elf32_Addr sh_addr; Elf32_Off sh_offset;
  Elf32_Word sh_size; Elf32_Word sh_link; Elf32_Word sh_info;
  Elf32_Word sh_addralign; Elf32_Word sh_entsize; } Elf32_Shdr;
typedef struct { Elf32_Word st_name; Elf32_Addr st_value;
  Elf32_Word st_size; unsigned char st_info; unsigned char st_other;
  Elf32_Section st_shndx; } Elf32_Sym;
typedef struct { Elf32_Addr r_offset; Elf32_Word r_info;
  Elf32_Sword r_addend; } Elf32_Rela;
typedef struct { Elf32_Addr r_offset; Elf32_Word r_info; } Elf32_Rel;
#endif
EOF
  say "host fix: wrote $WORKDIR/hostinc/elf.h"
fi

# 6b. file2alias.c uuid_t conflict: rename the kernel struct use via
# a guarded define injected at top, only once (idempotent marker).
F2A="$KERNEL_SRC/scripts/mod/file2alias.c"
if [ -f "$F2A" ] && ! grep -q 'MACOS_HOST_FIX' "$F2A"; then
  cp "$F2A" "$F2A.orig-macos"
  { echo '/* MACOS_HOST_FIX: avoid macOS <uuid/uuid.h> uuid_t clash */'
    echo '#define uuid_t kernel_uuid_t'
    cat "$F2A.orig-macos"
    echo '#undef uuid_t'
  } > "$F2A.tmp" && mv "$F2A.tmp" "$F2A"
  say "host fix: patched $F2A (backup: $F2A.orig-macos)"
else
  say "host fix: file2alias.c already patched or absent"
fi

# 6b2. file2alias.c TEE entry stub: Android LKM builds need no TEE
# MODULE_ALIAS generation; wrap do_tee_entry in #if 0 and provide a
# stub returning 0 (devtable entry stays, alias generation skipped).
# Separate marker so trees patched by an older script still get it.
if [ -f "$F2A" ] && ! grep -q 'MACOS_HOST_FIX_TEE' "$F2A"; then
  if grep -q 'do_tee_entry' "$F2A"; then
    [ -f "$F2A.orig-macos" ] || cp "$F2A" "$F2A.orig-macos"
    perl -0777 -i -pe 's{(/\* Looks like: tee:uuid \*/\nstatic int do_tee_entry.*?^\}\n)}{#if 0 /* MACOS_HOST_FIX_TEE: stubbed, Android LKM needs no TEE alias */\n$1#endif\nstatic int do_tee_entry(const char *filename, void *symval, char *alias)\n{\n\t(void)filename; (void)symval; (void)alias;\n\treturn 0;\n}\n}ms' "$F2A"
    if grep -q 'MACOS_HOST_FIX_TEE' "$F2A"; then
      say "host fix: stubbed do_tee_entry in $F2A"
    else
      warn "host fix: do_tee_entry pattern not matched in $F2A; left unchanged"
    fi
  else
    say "host fix: no do_tee_entry in file2alias.c; TEE stub skipped"
  fi
else
  say "host fix: TEE stub already applied or file2alias.c absent"
fi

# 6c. scripts/Makefile: comment out host tools an LKM build does not
# need (sortextable / extract-cert / insert-sys-cert). Their
# HOSTCFLAGS/HOSTLDLIBS lines are harmless left in place. Necessary
# tools (modpost lives in scripts/mod/Makefile, genksyms, kallsyms)
# are not touched. Note: --mode=descend vmlinux link may want
# sortextable/extract-cert back; restore from the .orig-macos backup
# or uncomment if the link step asks for them.
SMK="$KERNEL_SRC/scripts/Makefile"
if [ -f "$SMK" ] && ! grep -q 'MACOS_HOST_FIX disabled' "$SMK"; then
  if grep -Eq '^hostprogs-\$\(CONFIG_[A-Z_]+\)[[:space:]]*\+=[[:space:]]*(sortextable|extract-cert|insert-sys-cert)[[:space:]]*$' "$SMK"; then
    cp "$SMK" "$SMK.orig-macos"
    perl -i -pe 's{^(hostprogs-\$\(CONFIG_[A-Z_]+\)\s*\+=\s*(?:sortextable|extract-cert|insert-sys-cert)\s*)$}{# MACOS_HOST_FIX disabled (LKM build does not need it): $1}' "$SMK"
    say "host fix: commented sortextable/extract-cert/insert-sys-cert in $SMK (backup: $SMK.orig-macos)"
  else
    say "host fix: no sortextable/extract-cert hostprogs lines in $SMK; skipped"
  fi
else
  say "host fix: scripts/Makefile already patched or absent"
fi

# ---------- 7. configure + build ----------
cp "$CONFIG" "$OUT_DIR/.config"
MAKE_ARGS=(-C "$KERNEL_SRC" O="$OUT_DIR" ARCH=arm64
  CC="$CLANG_DIR/bin/clang" CLANG_TRIPLE=aarch64-linux-gnu-
  CROSS_COMPILE=aarch64-linux-gnu- LLVM=1 LLVM_IAS=1
  HOSTCFLAGS="-I$WORKDIR/hostinc" -j"$JOBS")
[ -n "${LOCALVERSION:-}" ] && MAKE_ARGS+=(LOCALVERSION="$LOCALVERSION")

"$MAKE" "${MAKE_ARGS[@]}" olddefconfig
# olddefconfig silently drops symbols whose host deps are missing;
# losing CFI/LTO/MODVERSIONS would produce a ko that cannot load.
for cfg in CONFIG_CFI_CLANG CONFIG_LTO_CLANG CONFIG_MODVERSIONS CONFIG_KPROBES; do
  if grep -q "^$cfg=y" "$CONFIG" && ! grep -q "^$cfg=y" "$OUT_DIR/.config"; then
    die "$cfg=y in device config but dropped by olddefconfig (missing host dep?); refusing to build a mismatched ko"
  fi
done
"$MAKE" "${MAKE_ARGS[@]}" modules_prepare

if [ "$MODE" = symvers ]; then
  # CRC authority = device/boot Module.symvers; modpost reads it.
  cp "$SYMVERS" "$OUT_DIR/Module.symvers"
  say "mode=symvers: using $SYMVERS as CRC authority"
else
  # descend built-ins so genksyms produces CRCs from this tree.
  say "mode=descend: building built-in objects for genksyms CRCs (slow)"
  "$MAKE" "${MAKE_ARGS[@]}" vmlinux || \
    warn "vmlinux link failed; continuing if Module.symvers was produced"
fi

"$MAKE" "${MAKE_ARGS[@]}" M="$LKM_SRC" modules

# ---------- 8. verify ----------
KO=$(find "$LKM_SRC" -maxdepth 2 -name '*.ko' | head -1)
[ -n "$KO" ] || die "no .ko produced under $LKM_SRC"
READELF="$CLANG_DIR/bin/llvm-readelf"; NM="$CLANG_DIR/bin/llvm-nm"
say "== result: $KO ($(stat -f%z "$KO" 2>/dev/null || stat -c%s "$KO") bytes)"
"$READELF" -p .modinfo "$KO" 2>/dev/null | grep -E 'vermagic|version=' || true
if command -v python3 >/dev/null 2>&1; then
  SYMVERS_ARG=""; [ "$MODE" = symvers ] && SYMVERS_ARG="$SYMVERS"
  python3 - "$KO" "$SYMVERS_ARG" <<'PYEOF' || warn "CRC verification reported problems (see above)"
import struct, sys
ko, symvers = sys.argv[1], sys.argv[2]
d = open(ko, 'rb').read()
assert d[:4] == b'\x7fELF' and d[4] == 2, 'not ELF64'
e_shoff, = struct.unpack_from('<Q', d, 0x28)
e_shentsize, e_shnum, e_shstrndx = struct.unpack_from('<HHH', d, 0x3a)
secs = []
for i in range(e_shnum):
    off = e_shoff + i * e_shentsize
    name, typ = struct.unpack_from('<II', d, off)
    offset, size = struct.unpack_from('<QQ', d, off + 24)
    secs.append((name, offset, size))
strtab_off = secs[e_shstrndx][1]
def secname(n):
    end = d.index(b'\0', strtab_off + n)
    return d[strtab_off + n:end].decode()
ver = None
for name, offset, size in secs:
    if secname(name) == '__versions':
        ver = (offset, size)
if not ver:
    print('__versions: section absent'); sys.exit(1)
entries = {}
for i in range(ver[1] // 64):
    crc, = struct.unpack_from('<Q', d, ver[0] + i * 64)
    nm = d[ver[0] + i * 64 + 8: ver[0] + i * 64 + 64].split(b'\0')[0].decode()
    entries[nm] = crc & 0xffffffff
print(f'__versions entries: {len(entries)}')
if symvers:
    ref = {}
    for line in open(symvers):
        f = line.split()
        if len(f) >= 2:
            ref[f[1]] = int(f[0], 16)
    bad = [(n, c, ref.get(n)) for n, c in entries.items() if ref.get(n) != c]
    if bad:
        for n, c, r in bad:
            print(f'CRC mismatch: {n} ko=0x{c:08x} symvers={r if r is None else hex(r)}')
        sys.exit(1)
    print(f'CRC check: {len(entries)}/{len(entries)} match {symvers}')
PYEOF
fi
if "$NM" "$KO" 2>/dev/null | grep -q ' __cfi_check$'; then
  say "CFI: __cfi_check defined, .cfi_jt symbols: $("$NM" "$KO" | grep -c '\.cfi_jt' || true)"
else
  warn "CFI: __cfi_check NOT found — check CONFIG_CFI_CLANG in config"
fi
say "done. Do not strip .BTF (CI artifacts are unstripped)."
