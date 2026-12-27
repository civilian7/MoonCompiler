# `uses X in 'file'` and `contains X in 'file'`

```text
python -I qualification/compiler-named-units/run_gate.py \
  --compiler <ppcx64> --config <moon-base.cfg> --output <new-directory>
```

The gate writes its sources into the output folder.

| Case | What it checks |
|---|---|
| `from-*` | A program names a unit below its folder, that unit one below itself (`/`) and one beside the program's folder (`..\`): built from the folder above, the source folder and another folder |
| `ppu-*` | A second build compiles nothing; a change of the deepest unit, `-B` and a missing ppu find the source again |
| `moved*` | The whole folder, ppus included, copied elsewhere: the sources of the new place count |
| `order-*` | The file beside the source goes before one of the current folder, that one before the unit path |
| `plain-and-full` | A file name without a folder, and a full path |
| `extension-*` | `X.pas` and `X.pp` in one folder: the one written is compiled; the other only when that one is missing |
| `include*` | A uses clause in an include file: from the folder of that file, else of the unit's source |
| `by-name` | A unit uses another by its name that only the program gives a file |
| `package-*` | `contains X in 'file'`, with a dotted name, beside a unit found by its name (a package takes units that are compiled already); a missing file is an error at its line |
