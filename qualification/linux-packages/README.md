# Dynamic packages on x86_64-linux

```sh
python3 -I qualification/linux-packages/run_gate.py \
  --compiler toolchain/bin/fpc --config toolchain/etc/moon-base.cfg \
  --product-config toolchain/etc/fpc.cfg --output /path/to/new/folder
```

`--only <case>` runs one case.

On Windows, with a toolchain that has the Linux target
(`scripts/linux-target`), the same cases are built there and run in a WSL
distribution:

```powershell
python -I qualification\linux-packages\run_gate.py `
  --compiler toolchain\bin\x86_64-win64\ppcx64.exe --config toolchain\bin\x86_64-win64\moon-base.cfg `
  --product-config toolchain\bin\x86_64-win64\fpc.cfg --distribution <name> --output <new folder>
```

## Cases

- `layers`, `layers-release`, `layers-nodebug`: three packages that require one
  another and a host. Classes, `is`/`as`, interfaces, generics, strings,
  dynamic arrays, exceptions in both directions, a thread variable, unit
  initialization and finalization order, and a `resourcestring` replaced at run
  time cross the package borders.
- `runtime`, `runtime-release`, `runtime-nodebug`: packages loaded while the
  program runs. Order of initialization and finalization, loading one a second
  time, thread variables in threads made before and after the package came,
  types and exceptions, a failing initialization, what is refused, and the end
  of a program with packages loaded and threads running in them.
- `delayed`, `delayed-release`, `delayed-nodebug`: functions imported
  `delayed`. A library is loaded by the first call and not before; integer,
  floating point, stack and variadic arguments and Microsoft's calling
  convention arrive; a missing library, a missing function and an import by
  number raise an exception with both names at the call, every time; 16 threads
  make the first call at once; no image needs a delayed library. Once in one
  program and once with the declarations in a package. Without `SysUtils` the
  message is written and the program ends with exit code 212.
- `asm`, `asm-release`, `asm-nodebug`: Win64's unwind directives in assembler
  routines. `.seh_pushreg` and the others that describe the code are dropped,
  `.PUSHNV` and `.SAVENV` save the register, `.seh_handler` is an error. A
  Pascal routine of Microsoft's convention keeps XMM6 to XMM15.
- `reraise`, `reraise-release`, `reraise-nodebug`: `raise` of a handler from
  inside the scope of an `autofree` variable. The variable is freed and the
  exception goes on, also when another exception is being handled around it.
- `realconst`, `realconst-release`, `realconst-nodebug`: a real constant is a
  `Double` as on Win64, in expressions, as an argument and through `Pi`, `Sqrt`
  and the like; it and `Val` are rounded once. An `Extended` variable keeps its
  80 bits, and a `Currency` literal all its digits.
- `whole`, `whole-release`, `whole-nodebug`: what every program needs. Text,
  floating point output, exceptions and an access violation through the
  unwinder, a thread, generics and RTTI.
- `stageN`: sources of `qualification/dynamic-packages` (the Win64 stages),
  each built without and with `-gw3`. The runner changes what names Windows:
  `'X.fpl'` becomes `'libX.so'`, `shim/Windows.pas` stands for the Windows
  unit, and one import from kernel32 is replaced by one from libc.
- `folders`, `folders-release`, `folders-nodebug`: a package whose units are in
  another folder than itself (`-FU`, `-FE`), with an old object file of a unit's
  name beside it.
- `no-pic`: a package refuses units compiled without `-Cg`.

## Contract

1. The units a package contains are compiled first, with `-Cg` and without
   `-FP`.
2. The `.dpk` is compiled; it yields `lib<name>.so` and `<name>.fcp`. With
   `$LIBPREFIX` the prefix stands instead of `lib`.
3. A program names the packages with `-FP<name>` (their folder with `-Fp`).
   The compiler makes its code position independent and the linker is told not
   to copy objects out of the libraries (`-z nocopyreloc`).

A program and its packages find the libraries in their own folder
(`$ORIGIN`); no `LD_LIBRARY_PATH` is needed.

## Loading while the program runs

`SysUtils` has `LoadPackage`, `InitializePackage`, `FinalizePackage`,
`UnloadPackage`, `AddModuleUnloadProc`/`RemoveModuleUnloadProc` and, here only,
`GetModuleHandle` and `IsStaleModuleAddress`.

- A name is a file name or path as `dlopen` takes it (`libSales.so`); nothing
  is added to it.
- The program must be linked with the RTL package (`-FP`); otherwise
  `LoadPackage` raises `EPackageError`.
- As on Windows only the package named is initialized. Load a package the
  program is not linked with before the ones that require it, or its units are
  not initialized and their thread variables have no place.
- Threads that use a package's thread variables need `cthreads` in the
  program. Each thread then reserves 16 MB of address space for them and makes
  as much of it usable as the loaded units need.

## Differences from Windows

- An exception raised in a handler replaces the handled one. Windows frees the
  handled exception before the `finally` parts of the handler run, Linux after
  them.
- A `WideString` typed constant of a package's unit is empty after
  `FinalizePackage` followed by `InitializePackage` without an unload.
