# Members behind a value: `X with (Name := Value)`

Sets members of an object or a record in the expression that gives it. Part of `{$mode unleashed}`.

```pascal
var Save := TButton.Create(Self) with (
  Parent := Panel,
  Caption := 'Save',
  Font.Size := 12,
  SetBounds(8, 8, 90, 28),
  OnClick := Sender => Store);

var Next := Point with (X := Point.X + 1);
```

| Entry | Meaning |
|---|---|
| `Name := Value` | a field or a property; `Font.Size := 12` and `Tag += 1` work too |
| `Method(...)` | a call; a result is ignored |

The entries are executed from the left. Only the names on their left side are members of the value: what is on the right of `:=` and in the parentheses of a call is read as if the `with` were not there. So `Caption := Caption` copies the caption of the form, and unlike in a `with` statement a new member of the class cannot change what other names mean.

The value of the expression is the object itself. Of a record it is a changed copy; the original keeps its values.

## Exceptions

If an entry raises an exception, an object that was created right there, `T.Create(...) with (...)`, is freed and the exception goes on, as when the constructor itself had raised it. So nothing leaks, and the variable that was to get the object keeps its value.

An object that existed before, `Edit with (Text := '')`, is not freed, and neither is one that a function returned: `NewEdit with (...)`. The entries before the exception have been executed.

`Warning:` do not hand the new object to something that keeps and frees it in an entry that others follow, such as `Items.Add(...)` of an owning list: if a later entry raises, the list has a freed object. Hand it over after the expression.
