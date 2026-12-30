# Units a package needs compiled first

```text
python -I qualification/compiler-package-rebuild/run_gate.py \
  --compiler <ppcx64> --config <moon-base.cfg> --output <new-directory>
```

Windows only. The gate writes its sources into the output folder. Each case checks the
error, that no internal error is printed, and that the package or program
builds once the named unit was compiled.

| Case | Error |
|---|---|
| A contained unit without a PPU, at its line and column | 10077 |
| The source of a unit below was changed | 10078, naming the file |
| A unit below was compiled again with another interface | 10079, naming both units |
| `-B` with a package | 10080 |
| Neither PPU nor source | 10022, as before |
| `-Fa` with a unit without a PPU | 10077 |

One more case builds a package whose units are in another folder than itself
(`-FU`, `-FE`), with an old object file of a unit's name beside it.
