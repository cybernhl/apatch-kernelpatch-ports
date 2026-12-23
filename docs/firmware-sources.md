# Official firmware sources for device evidence

Stock firmware is the strongest CRC evidence: the kernel in
`boot.img` carries the complete `__kcrctab`, which settles every
symbol CRC a built module imports. This page records where official
packages are found and how they are verified before use. Evidence
extracted from a package is recorded in the device folder
(`devices/<device>/README.md`) with its exact file name.

## Xiaomi / Redmi / POCO

- Index: [Xiaomi Firmware Updater](https://xmfirmwareupdater.com/miui/)
  — a community archive that indexes official MIUI/HyperOS releases
  by codename and links Xiaomi's own download servers
  (`*.d.miui.com` and Xiaomi's OTA mirrors). The index itself does
  not host the packages.
- Verify before trusting a package:
  - codename matches the device (`ro.product.device`),
  - version/incremental matches the device fingerprint, noting any
    suffix difference explicitly (e.g. sunstone device incremental
    `V14.0.6.0.TMQMIXX` vs the official global package
    `V14.0.6.0.TMQMIXM` — the boot kernel release and IKCONFIG were
    checked against the device before the CRC table was applied),
  - the first 10 hex characters of the package MD5 are embedded in
    the official file name (fastboot `.tgz` and recovery `.zip`
    alike); check them against the downloaded file.
- Prefer extracting only what is needed: a recovery package is an
  A/B OTA zip whose `payload.bin` is stored uncompressed, so the
  `boot` partition extents can be range-fetched from the payload
  manifest (a few tens of MB) instead of downloading the whole
  multi-GB package. A fastboot `.tgz` is a gzip stream and cannot be
  range-extracted the same way.
- After extraction, confirm the kernel release string inside
  `boot.img` matches the device `uname -r` character for character
  and compare the embedded IKCONFIG with the device config dump
  before applying any CRC from that kernel. A nearby release can
  carry a different kernel; never apply its table to another variant.
