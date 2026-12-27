# Exp

Compares `Exp` with a calculation in 45 digits (Python's `decimal`).

```powershell
python qualification/rtl-exp/run_gate.py `
  --compiler toolchain/bin/x86_64-win64/ppcx64.exe `
  --config toolchain/bin/x86_64-win64/moon-base.cfg `
  --output out/rtl-exp
```

- 65,000 arguments at `-O1` and `-O3`: between -1 and 1, over the whole range,
  with subnormal results, close to the largest result, and at and between the
  multiples of ln(2)/128 where the reduction changes. The worst error allowed is
  0.55 ulp, 0.8 ulp for subnormal results.
- Zero, -0, infinities, NaN, the last arguments with a finite and with a nonzero
  result.
- Neighboring arguments do not go backwards.
- `Exp` of a constant is the same as `Exp` at run time.
- The table and the constants in `rtl/x86_64/math.inc` are calculated again.
