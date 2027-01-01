# Type patterns: `X is T var V`

Test the type of an object and name it as that type in one step. Part of `{$mode unleashed}`.

```pascal
if Sender is TButton var Button then
  Button.Enabled := False
else if Sender is TEdit var Edit then
  Edit.Clear;
```

`X` is evaluated once. If the test holds, `V` is `X` as a `T`; otherwise it is `nil`. `T` is a class or an interface type; for an interface the object is asked once (`QueryInterface`).

The test binds like `is`: `A is TShape var S and S.Visible` is `(A is TShape var S) and S.Visible`.

## Scope

The variable belongs to the statement the test is in: the whole `if` with its `else`, the `while` with its body, the branch of a `match`. After the statement the name is free again, so the next `if`, and the next `else if`, can use it. In the initializer of a `var` or `const` the variable stays until the end of the block, like the declared one.

```pascal
Result := (Sender is TButton var Button) and Button.Enabled;
```

A test that is not reached (the right side of an `and`) leaves its variable `nil`, never undefined.

## Members: `X is T (Name: Pattern)`

```pascal
if Obj is TOrder (Total: > 1000, Paid: False) then
  Remind(TOrder(Obj));
if Obj is TOrder (Customer.Name: 'Kim') var Order then
  Show(Order);
if Obj is TCircle (Radius: var R) then
  WriteLn(R);
```

In the parentheses are fields or properties with a pattern each, all of which have to fit. The pattern is one value, a range `10..20`, a comparison `> 1000`, `var Name`, which always fits and names the value, or `(...)` for the members of the member: `Customer: (Age: 18..65)`. A list of values like `1, 2` is not possible here.

A member is read once and only if the ones before it fitted. `Customer.Name` does not fit if `Customer` is `nil`. In a `match` the parentheses can stand without a type: `match Point of (X: 0, Y: 0): 'origin';`.

## Not supported

`X is not T var V`, and types other than classes and interfaces.
