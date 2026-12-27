# Relocation facts in the header of a Win64 image

```text
python -I qualification/compiler-package-image/run_gate.py \
  --compiler <ppcx64> --config <moon-base.cfg> --output <new-directory>
```

Windows only. The gate writes its sources into the output folder and builds
everything twice, without and with a separate debug file (`-gw -Xg`).

| Case | What it checks |
|---|---|
| `Plain` | A package without absolute addresses: no relocation table, no "relocations stripped" flag, loaded elsewhere when its address is in use |
| `Placed` | One with absolute addresses: a table, no flag, loaded elsewhere too |
| `*Fixed` | The same with `-WN`: the flag stays and the loader refuses another address (error 487) |
| `*Aslr` | With `{$SETPEOPTFLAGS $140}` |
| `program*` | A program without relocations keeps the flag, one with `-WR` has the table; both run |
