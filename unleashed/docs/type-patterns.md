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

## Not supported

`X is not T var V`, and types other than classes and interfaces.
