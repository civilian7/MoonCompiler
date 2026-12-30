# Real numbers and their texts

A real constant in a source, a text read by `Val` and a number written by `Str`
are correctly rounded: the `Double` or the `Single` nearest to the text (a half:
the even one), and the digits of what is stored.

```text
python qualification/compiler-float-texts/run_gate.py \
  --compiler <ppcx64> --config <moon-base.cfg> --output <new-directory>
```

The gate asks a program built at `-O-` and `-O3` about generated numbers and
compares its answers with exact arithmetic in Python (`fractions`, `decimal`):

- `Val` into a `Double` and into a `Single`, from every kind of string: 1 to 200
  digits, any exponent, subnormal numbers, halves between two neighbours and
  what lies just beside them; and odd texts with their error positions;
- `Str` with and without a width and with places;
- the same texts as constants of a source: typed, named, assigned and as
  an argument.

The rules of `Str`:

- It writes at most 17 digits, 10 of a `Single`; zeros follow. With all of them
  a half goes to the even digit, with fewer away from zero.
- With 14 digits or fewer the number as it was written counts: when the shortest
  decimal that reads back as the `Double` is a half, it is rounded up, so
  `Str(1.005:0:2)` is `1.01`, though 1.00499999999999989 is stored. For a
  `Single` with 6 digits or fewer, a half that differs from the 10 digits
  only in the last two (by 20 at most) counts.

The table of powers, `rtl/inc/flt_pow5.inc`, must be what
`scripts/gen_flt_pow5.py` makes. The gate is for Win64: on Linux x86-64 `System`
uses the 80-bit `Extended` and another conversion; there the gate asks about
`Val` and the constants only, which are rounded once to the type they go into.
