# OPPO A5 (SDM450, msm-4.9.82) device evidence

Early device: no config dump from the device itself is available.
These files describe what CI actually builds against, not the OPPO
vendor kernel.

- `oppo-a5-4.9.82-config` — full `.config` produced by the CI flow:
  vanilla Linux `v4.9.82` `defconfig`, `CONFIG_LOCALVERSION="-perf"`,
  `TRACEPOINTS`/`EVENT_TRACING`/`TRACING`/`CONSTRUCTORS`/`MODVERSIONS`
  appended, then `olddefconfig` (which drops some appended symbols
  for unmet dependencies). Vanilla-defconfig-derived, **not** a
  device dump.
- `vermagic.txt` — measured module vermagic:
  `4.9.82-perf SMP preempt mod_unload modversions aarch64`.
- `oppo-a5-4.9.82-Module.symvers` — symbol CRC table reconstructed
  from the `__crc_*` genksyms symbols in the built-in objects of
  that vanilla tree/config. Reference only: the CI-built `.ko`
  currently carries an empty `__versions` section (CI runs only
  `modules_prepare`), and that device-verified behaviour is
  deliberately not changed without real device CRC evidence. See
  `kernel-4.9/oppo-a5-4.9.82/README.md`.
