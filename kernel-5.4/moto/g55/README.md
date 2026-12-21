# Moto G55 — reserved

Placeholder for a future Moto G55 KernelPatch port. There is no device
evidence yet: no `uname -a` / kernelrelease, no build fingerprint, no
config dump and no `boot.img` for this model, so no variant directory
or `.ko` exists here.

To start this port, provide from the device:

- `uname -a` (full kernelrelease, e.g. `5.4.xxx-moto-#####-g<hash>`)
- `getprop ro.build.fingerprint` and security patch level
- ideally a `boot.img` sharing link, so symbol CRCs can be proven
  against the real kernel `__kcrctab` before building

The G34 port under `../g34/` is the reference approach; kernel
internals must still be re-derived for the G55 kernel version/config
rather than matched by name.
