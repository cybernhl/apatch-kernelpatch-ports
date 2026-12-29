#!/usr/bin/env python3
"""Extract a 5-column Module.symvers from a stock vmlinux ELF.

The HONOR X9a stock kernel dump (`vmlinux.elf`, MagicOS 7.1.0.337,
5.4.274-qgki-g6bced53b6b8b) exposes the kernel's `__kcrctab` /
`__kcrctab_gpl` CRC arrays and the per-symbol `__ksymtab_<name>` symbol
table entries.  The `__ksymtab` entry data itself is zeroed in the dump,
but the address order of `__ksymtab_<name>` symbols matches the entry
order of `__kcrctab` / `__kcrctab_gpl`, so CRCs can be mapped back to
symbol names.

Export type is derived from the address range:
  [__start___ksymtab, __start___ksymtab_gpl)     -> EXPORT_SYMBOL
  [__start___ksymtab_gpl, __stop___ksymtab_gpl)  -> EXPORT_SYMBOL_GPL

Namespaces cannot be recovered from the zeroed `__ksymtab` entries; the
same 40 namespace declarations (15 VFS_internal + 25 USB_STORAGE) proven
on the HONOR X9a 5.4.233 stock kernel are applied when the symbols are
present in the dump.
"""
import argparse
import struct
import sys

# Namespace assignments proven on the HONOR X9a 5.4.233 stock kernel
# (see honor-x9a-5.4.233-qgki-Module.symvers).
VFS_NS = "VFS_internal_I_am_really_a_filesystem_and_am_NOT_a_driver"
NAMESPACES = {s: VFS_NS for s in (
    "dentry_open", "kern_path", "kernel_read", "kernel_write",
    "vfs_create", "vfs_fallocate", "vfs_getattr", "vfs_getxattr",
    "vfs_link", "vfs_listxattr", "vfs_mkdir", "vfs_rename",
    "vfs_rmdir", "vfs_setxattr", "vfs_unlink",
)}
NAMESPACES.update({s: "USB_STORAGE" for s in (
    "fill_inquiry_response", "usb_stor_Bulk_reset", "usb_stor_Bulk_transport",
    "usb_stor_CB_reset", "usb_stor_CB_transport", "usb_stor_access_xfer_buf",
    "usb_stor_adjust_quirks", "usb_stor_bulk_srb",
    "usb_stor_bulk_transfer_buf", "usb_stor_bulk_transfer_sg",
    "usb_stor_clear_halt", "usb_stor_control_msg", "usb_stor_ctrl_transfer",
    "usb_stor_disconnect", "usb_stor_host_template_init",
    "usb_stor_post_reset", "usb_stor_pre_reset", "usb_stor_probe1",
    "usb_stor_probe2", "usb_stor_reset_resume", "usb_stor_resume",
    "usb_stor_sense_invalidCDB", "usb_stor_set_xfer_buf",
    "usb_stor_suspend", "usb_stor_transparent_scsi_command",
)})


def parse_elf(path):
    data = open(path, "rb").read()
    if data[:4] != b"\x7fELF" or data[4] != 2 or data[5] != 1:
        sys.exit(f"{path}: not a little-endian ELF64 file")
    e_shoff = struct.unpack_from("<Q", data, 0x28)[0]
    e_shentsize, e_shnum, e_shstrndx = struct.unpack_from("<HHH", data, 0x3A)
    sections = []
    for i in range(e_shnum):
        o = e_shoff + i * e_shentsize
        name, stype = struct.unpack_from("<II", data, o)
        flags, addr, off, size = struct.unpack_from("<QQQQ", data, o + 8)
        sections.append((stype, addr, off, size, name))
    shstr = sections[e_shstrndx]
    shstr_data = data[shstr[2]:shstr[2] + shstr[3]]

    def sec_name(n):
        return shstr_data[n:shstr_data.find(b"\x00", n)].decode("latin1", "ignore")

    by_name = {}
    for idx, (stype, addr, off, size, string_off) in enumerate(sections):
        by_name.setdefault(sec_name(string_off), []).append((idx, stype, addr, off, size))

    symtab = by_name.get(".symtab")
    strtab = by_name.get(".strtab")
    if not symtab or not strtab:
        sys.exit(f"{path}: missing .symtab or .strtab section")
    _, _, sym_addr, sym_off, sym_size = symtab[0]
    str_off = strtab[0][3]

    syms = []
    for o in range(sym_off, sym_off + sym_size, 24):
        name, info, other, shndx, value, sz = struct.unpack_from("<IBBHQQ", data, o)
        end = data.find(b"\x00", str_off + name)
        nm = data[str_off + name:end].decode("latin1", "ignore")
        syms.append((nm, shndx, value))

    # vaddr -> file offset map from PROGBITS/NOBITS sections with addresses
    ranges = []
    for idx, (stype, addr, off, size, _) in enumerate(sections):
        if addr and stype in (1, 8):
            ranges.append((addr, off, size))

    def read_vaddr(vaddr, n):
        for addr, off, size in ranges:
            if addr <= vaddr < addr + size:
                fo = off + (vaddr - addr)
                return data[fo:fo + n]
        raise KeyError(hex(vaddr))

    return syms, read_vaddr


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("vmlinux", help="stock vmlinux ELF with __ksymtab_* symbols and __kcrctab arrays")
    ap.add_argument("output", help="output Module.symvers path ('-' for stdout)")
    args = ap.parse_args()

    syms, read_vaddr = parse_elf(args.vmlinux)
    by_name = {}
    for nm, shndx, value in syms:
        by_name.setdefault(nm, []).append(value)

    def sym_addr(name):
        vals = by_name.get(name)
        if not vals:
            sys.exit(f"missing symbol {name}")
        return vals[0]

    ks_start = sym_addr("__start___ksymtab")
    ks_gpl_start = sym_addr("__start___ksymtab_gpl")
    ks_gpl_end = sym_addr("__stop___ksymtab_gpl")
    crc_start = sym_addr("__start___kcrctab")
    crc_end = sym_addr("__stop___kcrctab")
    crc_gpl_start = sym_addr("__start___kcrctab_gpl")
    crc_gpl_end = sym_addr("__stop___kcrctab_gpl")

    non_gpl = sorted(
        (v, nm[len("__ksymtab_"):]) for nm, _, v in syms
        if nm.startswith("__ksymtab_") and ks_start <= v < ks_gpl_start
    )
    gpl = sorted(
        (v, nm[len("__ksymtab_"):]) for nm, _, v in syms
        if nm.startswith("__ksymtab_") and ks_gpl_start <= v < ks_gpl_end
    )

    if len(non_gpl) != (crc_end - crc_start) // 4:
        sys.exit(f"non-GPL mismatch: {len(non_gpl)} symbols vs {(crc_end - crc_start)//4} CRCs")
    if len(gpl) != (crc_gpl_end - crc_gpl_start) // 4:
        sys.exit(f"GPL mismatch: {len(gpl)} symbols vs {(crc_gpl_end - crc_gpl_start)//4} CRCs")

    rows = []
    for idx, (_, nm) in enumerate(non_gpl):
        crc = struct.unpack("<I", read_vaddr(crc_start + idx * 4, 4))[0]
        rows.append((nm, crc, "EXPORT_SYMBOL"))
    for idx, (_, nm) in enumerate(gpl):
        crc = struct.unpack("<I", read_vaddr(crc_gpl_start + idx * 4, 4))[0]
        rows.append((nm, crc, "EXPORT_SYMBOL_GPL"))

    exported = {nm for nm, _, _ in rows}
    missing_ns = sorted(set(NAMESPACES) - exported)
    if missing_ns:
        print(f"warning: namespaced symbols missing from export table: {missing_ns}", file=sys.stderr)

    rows.sort(key=lambda r: r[0])
    text = "".join(
        f"0x{crc:08x}\t{nm}\tvmlinux\t{etype}\t{NAMESPACES.get(nm, '')}\n"
        for nm, crc, etype in rows
    )

    if args.output == "-":
        sys.stdout.write(text)
    else:
        with open(args.output, "w") as fh:
            fh.write(text)
        print(
            f"wrote {len(rows)} symbols to {args.output} "
            f"(non_gpl={len(non_gpl)} gpl={len(gpl)} "
            f"namespaced={sum(1 for n, _, _ in rows if n in NAMESPACES)})",
            file=sys.stderr,
        )


if __name__ == "__main__":
    main()
