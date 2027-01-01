# Expression bodies: `function F: T => Value;`

A routine whose body is one expression or one statement. Part of `{$mode unleashed}`.

```pascal
function TOrder.Total: Currency => Price * Qty;
procedure TOrder.Add(N: Integer) => Inc(Qty, N);
constructor TBox.Create => FItems := TList.Create;
function Name(X: Integer): string => X > 1 ? 'many' : 'one';
function Max<T>(A, B: T): T => if A > B then A else B;
function Load: TBytes => raise ENotImplemented.Create(NameOf(Load));
```

For a function the expression is the result; for a procedure, a constructor or a destructor it is a statement. `=> { ... }` is a body with several statements, with the braces of a [lambda](lambda.md#braces).

It is the implementation of a routine. In a class the method is declared as always, and the body follows in the implementation part: `function Total: Currency;`. The generated code is that of `begin Result := Value; end`.
