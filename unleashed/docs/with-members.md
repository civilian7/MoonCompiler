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

If an entry raises an exception, the new object is not freed, as with the same statements below each other. Give a control its owner in the constructor, or use [`autofree`](autofree.md) or `try..finally` around the whole.
