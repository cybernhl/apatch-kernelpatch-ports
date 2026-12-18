#!/usr/bin/env python3
"""Compare two kernel modules: size, hashes, .modinfo and section sizes.

Usage: compare_elf.py <new.ko> <reference.ko>
"""
import hashlib
import struct
import sys


def parse_elf_sections(path):
    with open(path, "rb") as f:
        data = f.read()
    
    md5 = hashlib.md5(data).hexdigest()
    sha256 = hashlib.sha256(data).hexdigest()
    size = len(data)
    
    # ELF64 Header
    e_shoff = struct.unpack("<Q", data[40:48])[0]
    e_shentsize = struct.unpack("<H", data[58:60])[0]
    e_shnum = struct.unpack("<H", data[60:62])[0]
    e_shstrndx = struct.unpack("<H", data[62:64])[0]
    
    # String table
    shstr_offset = struct.unpack("<Q", data[e_shoff + e_shstrndx * e_shentsize + 24:e_shoff + e_shstrndx * e_shentsize + 32])[0]
    
    sections = {}
    for i in range(e_shnum):
        off = e_shoff + i * e_shentsize
        sh_name_idx = struct.unpack("<I", data[off:off+4])[0]
        sh_type = struct.unpack("<I", data[off+4:off+8])[0]
        sh_flags = struct.unpack("<Q", data[off+8:off+16])[0]
        sh_addr = struct.unpack("<Q", data[off+16:off+24])[0]
        sh_offset = struct.unpack("<Q", data[off+24:off+32])[0]
        sh_size = struct.unpack("<Q", data[off+32:off+40])[0]
        
        # Read name
        name_end = data.find(b"\x00", shstr_offset + sh_name_idx)
        name = data[shstr_offset + sh_name_idx:name_end].decode("ascii", errors="ignore")
        sections[name] = {"offset": sh_offset, "size": sh_size, "flags": sh_flags}
        
    # Extract vermagic from .modinfo if present
    modinfo_text = ""
    if ".modinfo" in sections:
        sec = sections[".modinfo"]
        modinfo_raw = data[sec["offset"]:sec["offset"]+sec["size"]]
        modinfo_text = modinfo_raw.decode("ascii", errors="ignore").replace("\x00", " | ")
        
    return {"size": size, "md5": md5, "sha256": sha256, "sections": sections, "modinfo": modinfo_text}


def main(argv):
    if len(argv) != 3:
        print("usage: compare_elf.py <new.ko> <reference.ko>", file=sys.stderr)
        return 2
    ci_path, orig_path = argv[1], argv[2]
    ci = parse_elf_sections(ci_path)
    orig = parse_elf_sections(orig_path)

    print("==================================================")
    print("          ELF BINARY COMPARISON REPORT           ")
    print("==================================================")
    print("CI Build Binary Size:       %d bytes" % ci["size"])
    print("Original Prebuilt Size:     %d bytes" % orig["size"])
    print("CI Build MD5:               %s" % ci["md5"])
    print("Original Prebuilt MD5:      %s" % orig["md5"])
    print("-" * 50)
    print("CI Build vermagic/modinfo:")
    print("  ", ci["modinfo"][:300])
    print("Original vermagic/modinfo:")
    print("  ", orig["modinfo"][:300])
    print("-" * 50)
    print("%-30s | %-15s | %-15s" % ("Section Name", "CI Size (hex)", "Orig Size (hex)"))
    print("-" * 65)
    all_sec_names = sorted(set(list(ci["sections"].keys()) + list(orig["sections"].keys())))
    for name in all_sec_names:
        if not name: continue
        ci_sz = "0x%x" % ci["sections"][name]["size"] if name in ci["sections"] else "MISSING"
        orig_sz = "0x%x" % orig["sections"][name]["size"] if name in orig["sections"] else "MISSING"
        print("%-30s | %-15s | %-15s" % (name, ci_sz, orig_sz))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
