# Who called: `CallerMemberName`

Three default values that are filled in where a routine is called. Part of `{$mode unleashed}`.

```pascal
procedure Log(const Msg: string;
  const Who: string = CallerMemberName;
  const FileName: string = CallerFileName;
  Line: Integer = CallerLineNumber);

procedure TOrder.Save;
begin
  Log('saved');   { 'saved', 'Save', 'orders.pas', 42 }
end;
```

| Name | Value at the call |
|---|---|
| `CallerMemberName` | the name of the routine the call is in; of a property in its getter and setter; of the unit or program in its main block |
| `CallerFileName` | the file name without its path |
| `CallerLineNumber` | the line |

In a nested routine or a lambda the name is that of the routine around it. An argument in the call replaces the value. They are constants, so the call costs what it does with the values written out, and they work without debug information. With `CallerMemberName`, `Changed` in the setter of `Price` gets `'Price'` and stays right when the property is renamed.

The three names have this meaning only as the default value of a parameter, and only if nothing else of that name is visible.
