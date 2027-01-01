# Lambdas `X => X * 2`

An anonymous function without the declaration around it. Part of `{$mode unleashed}`.

```pascal
var Names := People.Where(P => P.Age >= 18).Map(P => P.Name);
List.Sort(TComparer<TPerson>.Construct((A, B) => A.Age - B.Age));
Button.OnClick := Sender => Close;
Run(() => WriteLn('now'));
```

| Form | Body |
|---|---|
| `X => Expr` | the value is the result; for a procedure the expression is a statement |
| `X => Target := Expr` | one assignment, also `+=` and the like; a procedure |
| `X => begin ... end` | statements; `Result := ...` or `Exit(...)` gives the value |
| `X => { ... }` | the same |

One parameter needs no parentheses, none is `()`. A parameter that is not used can be `_`, also several times. `()` also fits a target that has parameters, none of which the body uses: `Button.OnClick := () => Close`. Leaving out only some of them is an error. Parameters have no types: a lambda whose types matter to the reader is an anonymous function.

## Braces

```pascal
Button.OnClick := () => {
  Save;            { a comment, as everywhere }
  Close;
};
```

A `{` that follows `=>` on the same line, with nothing but blanks between them, is the `begin` of the body, and the `}` that belongs to it its `end`. Everywhere else, on the next line too, `{ ... }` is a comment, inside of the body as well, and `{$...}` is always a directive. So `X => { note } X + 1` is not a comment before `X + 1`: put a comment behind the arrow in `(* *)`.

Code with such a body cannot be commented out with `{ ... }`, as the comment ends at the first `}`. Use `//`, `(* *)` or `{$IFDEF}`.

## Where the types come from

From what the lambda goes to: a parameter, a variable, a property, an array element or a function result whose type is a `reference to`, a procedural type or a method type. A lambda that captures something needs a `reference to`, as an anonymous function does.

`var F := X => X + 1` is an error: nothing says what `X` is. Write `var F: TFunc<Integer, Integer> := X => X + 1`.

## Overloads and generics

The number of parameters and the value of the body choose between overloads. With `Ov(F: TFunc<Integer, Integer>)` and `Ov(F: TFunc<Integer, string>)`, `Ov(X => X + 1)` calls the first one and `Ov(X => X.ToString)` the second. The value of a `begin ... end` body does not take part: with such overloads use an anonymous function.

`() => ...` goes to an overload without parameters first, and only then to one that has some. Where a lambda fits several overloads alike, the one with a `reference to` is taken, then the one with a method, then the one with a plain routine: `TComparer<T>.Construct((A, B) => A.Age - B.Age)`.

The type parameters of a generic routine are found from the other arguments, then from the value of the body, so `Map<R>(F: TFunc<T, R>)` is called as `Map(X => X.ToString)`. This works without the modeswitch `implicitfunctionspecialization` when no other routine has the name.

## Captured variables

A lambda captures variables like an anonymous function, by reference. Each iteration of a loop has its own inline variables, see [Inline Variables](inline-vars.md#closures-in-loops).
