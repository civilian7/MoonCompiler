# `A ? B : C`

The value `B` if the condition `A` is `True`, otherwise `C`. Part of `{$mode unleashed}`.

```pascal
var Size := Count > 100 ? 'large' : 'small';
Panel.Color := Active ? clWhite : clSilver;
List.Map(X => X > 0 ? X : 0);
```

It is the expression `if A then B else C` in a shorter form, see [Statement Expressions](statement-expressions.md): only the value that is needed is evaluated, and both get a common type. `A > 3 ? nil : 5` is an `Integer?`.

It binds looser than every other operator, comparisons included, and groups from the right:

```pascal
A = 3 ? 'three' : A = 5 ? 'five' : 'other'
(Busy ? 1 : 2) + 10                          // without the parentheses: 2 + 10
```

The condition is a `Boolean`. Pascal's own precedence applies in it: `(A > 3) and (A < 9) ? B : C`.

If both values and the condition are constant, so is the expression: `const Wide = SizeOf(Pointer) = 8 ? 1 : 2;`.

## Beside the other question marks and colons

- `A ?[1, 2] : B` is read as the operator `?[`. Put a space between them: `A ? [1, 2] : B`.
- After a value type in an expression `?` belongs to the type: `SizeOf(Integer?)`. After a class it is the operator: `Sender is TButton ? 1 : 2`.
- `WriteLn(A ? B : C:8)` is the value in 8 columns. The same goes for the format in `$'{A ? B : C:8}'`.
