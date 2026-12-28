# Dynamic packages on x86_64-linux

```sh
python3 -I qualification/linux-packages/run_gate.py \
  --compiler toolchain/bin/fpc --config toolchain/etc/moon-base.cfg \
  --product-config toolchain/etc/fpc.cfg --output /path/to/new/folder
```

`--only <case>` runs one case.

## Cases

- `layers`, `layers-release`, `layers-nodebug`: three packages that require one
  another and a host. Classes, `is`/`as`, interfaces, generics, strings,
  dynamic arrays, exceptions in both directions, a thread variable, unit
  initialization and finalization order, and a `resourcestring` replaced at run
  time cross the package borders.
- `stageN`: sources of `qualification/dynamic-packages` (the Win64 stages),
  each built without and with `-gw3`. In stage6 the one import from kernel32 is
  replaced by the same kind of import from libc. Stages that test what is
  specific to PE, or `LoadPackage`, are not listed.
- `no-pic`: a package refuses units compiled without `-Cg`.

## Contract

1. The units a package contains are compiled first, with `-Cg` and without
   `-FP`.
2. The `.dpk` is compiled; it yields `lib<name>.so` and `<name>.pcp`.
3. A program names the packages with `-FP<name>` (their folder with `-Fp`).
   The compiler makes its code position independent and the linker is told not
   to copy objects out of the libraries (`-z nocopyreloc`).

A program and its packages find the libraries in their own folder
(`$ORIGIN`); no `LD_LIBRARY_PATH` is needed.

Not supported: `LoadPackage` of a package at run time.
