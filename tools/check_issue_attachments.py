#!/usr/bin/env python3
"""Check device-info issue attachments and summarise them as Markdown.

Attachments are untrusted input: this script only parses them (text, gzip,
zip, ELF section headers) and never executes anything from them. Zip entries
are read in memory with path-traversal and size limits.

Usage:
  check_issue_attachments.py --body-file issue-body.md --out summary.md
  check_issue_attachments.py --attachments-dir DIR --out summary.md   (local test)

Writes the summary to --out and, when $GITHUB_OUTPUT is set, emits
complete=true|false for the workflow to label the issue.
"""
import argparse
import gzip
import io
import os
import re
import struct
import sys
import urllib.request
import zipfile

MARKER = "<!-- device-info-check -->"
MAX_DOWNLOAD = 50 * 1024 * 1024      # per attachment
MAX_ZIP_ENTRY = 32 * 1024 * 1024     # per .ko inside a zip
MAX_ZIP_ENTRIES = 64
MAX_CONFIG = 16 * 1024 * 1024        # decompressed kernel config
ATTACHMENT_RE = re.compile(
    r"https://github\.com/user-attachments/(?:files|assets)/[^\s)\"'<>]+")
CONFIG_KEYS = [
    "CONFIG_MODVERSIONS", "CONFIG_MODULES", "CONFIG_CFI_CLANG",
    "CONFIG_LTO_CLANG", "CONFIG_SHADOW_CALL_STACK", "CONFIG_KPROBES",
    "CONFIG_PREEMPT", "CONFIG_MODULE_UNLOAD", "CONFIG_LOCALVERSION",
    "CONFIG_ARM64", "CONFIG_CC_VERSION_TEXT",
]


def clean(value):
    """Make an untrusted string safe inside a Markdown code span."""
    return str(value).replace("`", "'").replace("\r", " ").replace("\n", " ")


def download(url):
    req = urllib.request.Request(url, headers={"User-Agent": "device-info-check"})
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = resp.read(MAX_DOWNLOAD + 1)
    if len(data) > MAX_DOWNLOAD:
        raise ValueError(f"attachment exceeds {MAX_DOWNLOAD} bytes")
    return data


def parse_info(text):
    """Extract kernel release / fingerprint / props from an info txt."""
    out = {}
    m = re.search(r"Linux version (\S+)", text)
    if m:
        out["kernel_release"] = m.group(1)
    else:
        m = re.search(r"\bLinux \S+ (\d+\.\d+\.\d+[^\s]*)", text)
        if m:
            out["kernel_release"] = m.group(1)
    for line in text.splitlines():
        line = line.strip()
        if re.match(r"^[\w.-]+/[\w.-]+/[\w.-]+:\d+/[^:]+/[^:]+:user/", line):
            out.setdefault("fingerprint", line)
    for key in ("ro.product.model", "ro.product.device", "ro.board.platform",
                "ro.build.version.incremental", "ro.build.version.release",
                "ro.build.version.security_patch"):
        m = re.search(rf"\[{re.escape(key)}\]:\s*\[([^\]]*)\]", text)
        if not m:  # template Step 2: "key:" marker line, value on next line
            m = re.search(rf"^{re.escape(key)}:\s*\n(.+)$", text, re.M)
        if m:
            out[key] = m.group(1).strip()
    if "config.gz" in text:
        out["config_gz_mentioned"] = True
    return out


def parse_config(text):
    out = {}
    for key in CONFIG_KEYS:
        m = re.search(rf"^{key}=(.*)$", text, re.M)
        if m:
            out[key] = m.group(1).strip()
        elif re.search(rf"^# {key} is not set$", text, re.M):
            out[key] = "not set"
    m = re.search(r"# Linux/\w+ (\S+) Kernel Configuration", text)
    if m:
        out["_kernel_version"] = m.group(1)
    return out


def parse_ko(data):
    """Parse an ELF .ko: .modinfo vermagic + __versions entries.

    __versions is parsed as struct modversion_info entries (unsigned long
    crc + char name[56]); never by raw string search, which would match
    debug-info strings and read garbage as a CRC.
    """
    if data[:4] != b"\x7fELF":
        raise ValueError("not an ELF file")
    is64 = data[4] == 2
    endian = "<" if data[5] == 1 else ">"
    if is64:
        e_shoff = struct.unpack_from(endian + "Q", data, 0x28)[0]
        e_shentsize, e_shnum, e_shstrndx = struct.unpack_from(
            endian + "HHH", data, 0x3A)
    else:
        e_shoff = struct.unpack_from(endian + "I", data, 0x20)[0]
        e_shentsize, e_shnum, e_shstrndx = struct.unpack_from(
            endian + "HHH", data, 0x2E)
    sections = []
    for i in range(e_shnum):
        off = e_shoff + i * e_shentsize
        if is64:
            name, _type, _flags, _addr, offset, size = struct.unpack_from(
                endian + "IIQQQQ", data, off)
        else:
            name, _type, _flags, _addr, offset, size = struct.unpack_from(
                endian + "IIIIII", data, off)
        sections.append((name, offset, size))
    if not sections or e_shstrndx >= len(sections):
        raise ValueError("no section headers")
    _, str_off, str_size = sections[e_shstrndx]
    strtab = data[str_off:str_off + str_size]

    def sec_name(idx):
        end = strtab.find(b"\x00", idx)
        return strtab[idx:end].decode("utf-8", "replace")

    result = {}
    for name_idx, offset, size in sections:
        name = sec_name(name_idx)
        body = data[offset:offset + size]
        if name == ".modinfo":
            for entry in body.split(b"\x00"):
                if entry.startswith(b"vermagic="):
                    result["vermagic"] = entry[9:].decode("utf-8", "replace")
        elif name == "__versions":
            entry_size = 64 if is64 else 60
            crc_size = 8 if is64 else 4
            entries = {}
            for j in range(0, len(body) - entry_size + 1, entry_size):
                crc = int.from_bytes(body[j:j + crc_size], "little"
                                     if endian == "<" else "big")
                sym = body[j + crc_size:j + entry_size].split(b"\x00")[0]
                entries[sym.decode("utf-8", "replace")] = crc
            result["versions_count"] = len(entries)
            if "module_layout" in entries:
                result["module_layout"] = f"0x{entries['module_layout']:08x}"
    return result


def analyse(name, data, report):
    lower = name.lower()
    if lower.endswith(".zip"):
        with zipfile.ZipFile(io.BytesIO(data)) as zf:
            infos = zf.infolist()[:MAX_ZIP_ENTRIES]
            for info in infos:
                entry = info.filename
                if entry.startswith("/") or ".." in entry.split("/"):
                    report["notes"].append(f"skipped unsafe zip entry `{entry}`")
                    continue
                if not entry.lower().endswith(".ko"):
                    continue
                if info.file_size > MAX_ZIP_ENTRY:
                    report["notes"].append(f"skipped oversized `{entry}`")
                    continue
                try:
                    with zf.open(info) as fh:
                        raw = fh.read(MAX_ZIP_ENTRY + 1)
                    if len(raw) > MAX_ZIP_ENTRY:
                        raise ValueError("zip entry exceeds size limit")
                    ko = parse_ko(raw)
                    ko["file"] = entry
                    report["modules"].append(ko)
                except Exception as exc:  # untrusted input: report, don't crash
                    report["notes"].append(f"`{entry}`: could not parse ({exc})")
    elif lower.endswith(".gz"):
        with gzip.GzipFile(fileobj=io.BytesIO(data)) as fh:
            raw = fh.read(MAX_CONFIG + 1)
        if len(raw) > MAX_CONFIG:
            raise ValueError("decompressed config exceeds size limit")
        text = raw.decode("utf-8", "replace")
        if "CONFIG_" in text:
            report["config"] = parse_config(text)
            report["config_file"] = name
        else:
            report["notes"].append(f"`{name}`: gzip but no kernel config inside")
    elif lower.endswith((".txt", ".md", ".log")):
        text = data.decode("utf-8", "replace")
        if text.count("CONFIG_") > 20:
            report["config"] = parse_config(text)
            report["config_file"] = name
        else:
            info = parse_info(text)
            if info:
                report["info"].update(info)
                report["info_file"] = name
            else:
                report["notes"].append(f"`{name}`: no kernel info recognised")
    else:
        report["notes"].append(f"`{name}`: unsupported attachment type, skipped")


def summarise(report):
    info, config, modules = report["info"], report["config"], report["modules"]
    release = info.get("kernel_release", "")
    warnings = []
    config_ok = bool(config)
    if config and release and config.get("_kernel_version"):
        base = release.split("-", 1)[0]
        if config["_kernel_version"] != base:
            config_ok = False
            warnings.append(
                f"config kernel version {config['_kernel_version']} does not "
                f"match device kernel {release} — config may be from a "
                "different build/version")
    modules_ok = False
    for ko in modules:
        vermagic_release = ko.get("vermagic", "").split(" ", 1)[0]
        if release and vermagic_release == release:
            modules_ok = True
        elif release and vermagic_release:
            warnings.append(
                f"module {ko.get('file', '?')} vermagic release "
                f"{vermagic_release} does not match device kernel {release}")
    complete = bool(release) and (config_ok or modules_ok)
    lines = [MARKER, "## Device-info automated check", ""]
    lines.append(f"**Result:** {'complete — ready for maintainer review' if complete else 'incomplete — see below'}")
    lines.append("")
    for warning in warnings:
        lines.append(f"- ❌ Mismatch: {clean(warning)}")
    if warnings:
        lines.append("")
    if info:
        lines.append("### Device / kernel (from info txt)")
        for key in ("kernel_release", "fingerprint", "ro.product.model",
                    "ro.product.device", "ro.board.platform",
                    "ro.build.version.incremental", "ro.build.version.release",
                    "ro.build.version.security_patch"):
            if key in info:
                lines.append(f"- {key}: `{clean(info[key])}`")
        lines.append("")
    else:
        lines.append("- ❌ No info txt with a kernel release found "
                     "(required: `device-info.txt` from Step 2).")
    if config:
        lines.append(f"### Kernel config (`{report.get('config_file', 'config')}`)")
        if "_kernel_version" in config:
            lines.append(f"- config kernel version: `{clean(config['_kernel_version'])}`")
        for key in CONFIG_KEYS:
            if key in config:
                lines.append(f"- {key}={clean(config[key])}")
        lines.append("")
    else:
        lines.append("- ⚠️ No kernel config found "
                     "(`device-config.gz` / `.txt` from Step 3 is very important).")
    if modules:
        lines.append("### Stock modules")
        for ko in modules:
            lines.append(
                f"- `{clean(ko['file'])}`: vermagic `{clean(ko.get('vermagic', '?'))}`, "
                f"__versions {ko.get('versions_count', 0)} entries, "
                f"module_layout `{ko.get('module_layout', 'absent')}`")
        lines.append("")
    else:
        lines.append("- ⚠️ No stock `.ko` found "
                     "(`device-modules.zip` from Step 4 is optional but highly valuable).")
    if report["notes"]:
        lines.append("### Notes")
        lines.extend(f"- {clean(n)}" for n in report["notes"])
        lines.append("")
    lines.append("A maintainer reviews this and adds or verifies the target "
                 "manually; no build is auto-generated from issue data.")
    return "\n".join(lines) + "\n", complete


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--body-file")
    ap.add_argument("--attachments-dir")
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    report = {"info": {}, "config": {}, "modules": [], "notes": []}
    if args.attachments_dir:
        for name in sorted(os.listdir(args.attachments_dir)):
            path = os.path.join(args.attachments_dir, name)
            if os.path.isfile(path):
                with open(path, "rb") as fh:
                    try:
                        analyse(name, fh.read(), report)
                    except Exception as exc:
                        report["notes"].append(f"`{name}`: {exc}")
    elif args.body_file:
        with open(args.body_file, encoding="utf-8", errors="replace") as fh:
            body = fh.read()
        urls = sorted(set(ATTACHMENT_RE.findall(body)))
        if not urls:
            report["notes"].append("no attachments found in the issue body")
        for url in urls:
            name = url.rstrip("/").rsplit("/", 1)[-1]
            try:
                analyse(name, download(url), report)
            except Exception as exc:
                report["notes"].append(f"could not download/parse `{name}`: {exc}")
    else:
        ap.error("one of --body-file / --attachments-dir is required")

    summary, complete = summarise(report)
    with open(args.out, "w", encoding="utf-8") as fh:
        fh.write(summary)
    print(summary)
    gh_out = os.environ.get("GITHUB_OUTPUT")
    if gh_out:
        with open(gh_out, "a", encoding="utf-8") as fh:
            fh.write(f"complete={'true' if complete else 'false'}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
