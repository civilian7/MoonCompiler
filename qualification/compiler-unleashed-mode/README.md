# Unleashed mode: mode markers, single-character resourcestrings, UTF-8 sources

```text
python qualification/compiler-unleashed-mode/run_gate.py \
  --compiler <ppcx64> --config <moon-base.cfg> --output <new-directory>
```

| Case | What it checks |
|---|---|
| `marker-cmdline-unleashed`, `marker-cmdline-objfpc` | A program whose mode comes from `-M` on the command line uses a unit that declares `{$mode delphi}`. The program must still see its own marker (`FPC_UNLEASHED` / `FPC_OBJFPC`) and not `FPC_DELPHI`. The markers are system macros shared by all modules; a `$MODE` directive used to leave them changed for every module compiled after it. In the product profile this always happened, because the pinned memory manager unit is compiled first and declares `{$mode delphi}` |
| `marker-directive-delphi` | The reverse direction: a Delphi-mode program using an unleashed unit |
| `resourcestring-single-char`, `-fc` | A `resourcestring` of one character outside ASCII (`'예'`, `'é'`) is a WideChar constant and was rejected with "Illegal expression". Two characters and ASCII were fine |
| `utf8-unleashed-default` | Unleashed mode reads a source without BOM and without `-Fc` as UTF-8. The historical ISO-8859-1 default split a two-letter Korean literal into six characters |
| `interpolated-string-unicode` | `$'{N}건 조회했습니다.'` is ten characters. The interpolation was built in an AnsiString, so in a Unicode string profile every non-ASCII fragment went through the ANSI code page (thirteen characters, broken text) |
| `statement-expression-string` | `if` / `case` expressions whose branches are string constants are a `string`. They were a ShortString: a 300-character constant came out as 255 characters, `'한글'` went through the ANSI code page |
| `auto-property-no-constructor` | Auto-property initializers (`property Width: Integer = 800;`) of a class without a constructor of its own. Only the direct parent's constructors were inherited, so a TPersistent descendant (TObject.Create is two levels up) kept 0 |
| `generic-method-other-unit` | Generic methods of a class declared in another unit, specialized in the program. One hands a method of a specialized class (`TBox<T>.Ask`) to a `TProc`: the function reference interface was put inside the specialization, whose nested types must all come from its generic (internal error 201202041). The other has an anonymous function, which got the specialization flag only after the check for a method of a type from another unit (error 03354, then EListError) |
| `utf8-delphi-control` | Control: Delphi mode keeps its historical default unchanged |
| `currency-real-mix`, `-o1`, `-o2`, `-o3` | An operation between a `Currency` and a real operand (`C * A`, `C / A`, `C + A`, comparisons) is computed in double on the scaled Int64 and rounded to four decimals, half to even, only when the result is stored in a `Currency`. The real operand used to be converted to `Currency` first: `1000000 * 0.03545` was 35400 or 35500 instead of 35450, and `Double := C + A` lost the fifth decimal. The program holds the values Delphi 13 Win64 computes for 16 operand tuples in 136 forms and for the literal, constant, inlined and constant-propagated forms |
| `currency-quotient`, `-o1`, `-o2`, `-o3` | `Currency / Integer` is a `Currency` that is not rounded until it is stored: `(C / 3) * 3` is `C` (it was 0.9999 for 1), `Double := C / 3` is 0.3333333333333333 (it was 0.3333), and `Round`, comparisons and further operations take the unrounded value. `Currency / Currency` is a real number (a `Variant` receives a Double). Stored in a `Currency`, both remain the exact 128-bit quotient rounded half to even, also where Delphi's double division loses the last digits. The program holds Delphi 13 Win64's values for 18 operand tuples in 102 forms and for the literal, constant, inlined and constant-propagated forms |
| `is-type-operand`, `is-class-ref-operand` | `O is TFoo and B` is `(O is TFoo) and B`, as in Delphi: a type on the right of `is` ends the test, and `and`, `or`, `xor`, `=`, `<>` and `in` take its result (it was read as `O is (TFoo and B)` and did not compile). The first program holds Delphi 13 Win64's values, with the parenthesized forms that compiled before. The second must not compile: with a class reference variable the operand is still an expression, `O is CV and B` tests against `CV and B` |

Expected values are Unicode code points (U+C608 = 50696, U+D55C = 54620, ...),
not the current compiler's output.
