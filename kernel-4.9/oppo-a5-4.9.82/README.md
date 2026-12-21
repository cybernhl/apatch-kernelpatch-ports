# OPPO A5 (SDM450, msm-4.9.82) KernelPatch port

Reference 4.9 port for APatch KernelPatch (`kernelpatch.ko`), and the
approach reference for the later Pixel 3 / Moto G34 ports (semantics
carried over, internals re-derived per kernel version — see the
patches README).

- **Device**: OPPO A5 (`SDM450`)
- **Kernel**: `msm-4.9.82`
- **Vermagic** (measured from a local build following the CI flow
  exactly): `4.9.82-perf SMP preempt mod_unload modversions aarch64`
  (also in [`devices/oppo-a5/vermagic.txt`](../../devices/oppo-a5/vermagic.txt))
- **Patches**: [`apatch/patches/`](apatch/patches/README.md) —
  `0001` device compat shims, `0002` execve two-path argv semantics
  (fix22, verified on-device 2026-11-07 per the patches README).
- **Build entry**: CI job `build-oppo-a5` in
  [`.github/workflows/build-lkms.yml`](../../.github/workflows/build-lkms.yml);
  locally, `apatch/build.sh` applies the patches to a KernelPatch
  `d4c88d6` checkout, then the module is built against a prepared
  4.9.82 tree as in the workflow.

## Config, vermagic and Module.symvers

This is an early device: no config dump from the device itself is
available. What CI actually builds against is vanilla Linux `v4.9.82`
`defconfig` with `CONFIG_LOCALVERSION="-perf"` plus
`TRACEPOINTS`/`EVENT_TRACING`/`TRACING`/`CONSTRUCTORS`/`MODVERSIONS`
appended before `olddefconfig` (some appended symbols are dropped by
`olddefconfig` for unmet dependencies — the saved config is the
post-`olddefconfig` result, i.e. what the build really uses):

- [`devices/oppo-a5/oppo-a5-4.9.82-config`](../../devices/oppo-a5/oppo-a5-4.9.82-config)
  — full `.config` from that flow. **Vanilla-defconfig-derived, not a
  device dump.**
- [`devices/oppo-a5/vermagic.txt`](../../devices/oppo-a5/vermagic.txt)
- [`devices/oppo-a5/oppo-a5-4.9.82-Module.symvers`](../../devices/oppo-a5/oppo-a5-4.9.82-Module.symvers)
  — symbol CRC table (8,991 entries: 4,337 `EXPORT_SYMBOL` +
  4,654 `EXPORT_SYMBOL_GPL`, no conflicts) reconstructed from the
  `__crc_*` absolute symbols genksyms embeds in the built-in objects
  of that same vanilla tree/config. It describes the CI build tree, **not** the
  OPPO vendor kernel: there is no device `boot.img` / `__kcrctab`
  comparison for this target.

## CRC evidence status — read before changing the build

Measured 2026-12-17 by reproducing the CI flow locally: the produced
`kernelpatch.ko` has vermagic
`4.9.82-perf SMP preempt mod_unload modversions aarch64` and an
**empty `__versions` section (0 bytes)**, because CI only runs
`modules_prepare`, which produces no `Module.symvers` for modpost to
fill CRCs from. That is the historically device-verified behaviour
of this target.

Decision: **the CI/build flow is deliberately left unchanged.**
Feeding the reconstructed vanilla-tree `Module.symvers` into the
build would stamp CRCs from a substitute tree that has never been
proven against the OPPO vendor kernel; if they disagree with the
device, a currently-working module would start failing with
`disagrees about version of symbol`. The symvers file is therefore
documentation/reference only. Revisit only with real device evidence
(a `boot.img` `__kcrctab` table or stock-module CRC union) proving
which CRCs the device kernel actually expects.
