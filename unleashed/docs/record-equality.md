# Comparing records: `A = B`

`=` and `<>` compare two records of the same type field by field. Part of `{$mode unleashed}`.

```pascal
type
  TPoint = record
    X, Y: Integer;
  end;

if OldPos <> NewPos then
  Move;
```

Every field is compared with its own `=`: strings by their text, arrays by their elements, records inside by their fields, objects by their address. Comparison ends at the first difference, and nothing is compared that lies between the fields.

An operator `=` that the record declares is used instead; if it declares only `=`, `<>` is its negation.

A record with a variant part, or with a field that has no `=`, cannot be compared; the message names the field. Declare the operator for such a record.
