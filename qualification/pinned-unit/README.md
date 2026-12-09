# Pinned unit

`--pinned-unit=<name>=<source-file>` makes the compiler take the specified unit
from exactly that source file. For a pinned unit, packages, normal search paths
and PPU files elsewhere are ignored, and `uses ... in 'another file'` is an
error. The one PPU it uses is its own in the units' output folder (`-FU`), while
it is up to date: compiling a pinned unit writes `<unit>.pin` beside its PPU
(the source's full name, size and CRC-32, and the PPU's checksum), and the PPU
is loaded only when that still matches - otherwise the pinned file is compiled
again. Before this the unit (the product memory manager) was compiled in every
build.

The mechanism pins the source, not its hash: the file can be changed together
with the compiler and will then be rebuilt. Other units continue to resolve in
the usual way.

`run.ps1` checks the following on Win64:

- the pinned source takes precedence over an external source or PPU of the
  same name;
- explicit bypass through `uses ... in` is rejected;
- a missing pinned file makes the build fail;
- unpinned units still resolve through `-Fu`;
- without `-B`, the pinned unit's own up-to-date PPU is used again; a PPU of
  the name made from another source in the output folder, or a pinned source
  that changed, compiles the pinned file;
- `--required-first-unit=<name[,name...]>` checks the ordered prefix of units
  actually included after conditional compilation and rejects an absence,
  a different order, or a hidden `{$IFDEF}` name.

`run.sh` checks the same contract on Linux through the installed product driver
`toolchain/bin/fpc` and its exact `toolchain/etc/fpc.cfg`.
A bare `ppcx64 -n` must not be used here: the configuration supplies system
linker paths, including `libgcc_s`, required by the built-in x86-64 PSABIEH.

`python precedence_gate.py --compiler PATH --config PATH --output DIR` checks
command-line precedence over response-file pins at `-O-`, `-O2`, and `-O3`.
An explicit pin must retain its priority even when it repeats the config's
source. Conflicting config pins still fail; repeated identical config pins
and replacement by a later command-line pin remain valid.
