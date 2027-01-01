# Nullable types `Integer?`

`T?` is `T` or `nil`: a value type that can say "there is none". Part of `{$mode unleashed}`.

```pascal
var
  Age: Integer?;                      // nil from the start
  Birth: TDateTime?;

Age := 41;
Age := nil;
if Age <> nil then
  WriteLn(Age.Value);
WriteLn(Age ?? 0);                    // the value, or 0
Age ??= 18;                           // assigned only if it is nil
```

`T` can be any ordinal, floating point, string, set, array or record type, and a type parameter. A class, an interface, a pointer, a dynamic array and a `Variant` have a `nil` (or `Null`) of their own: `TObject?` is an error.

`Integer?` is one type in all units, so a `TList<Integer?>` of one unit can be passed to another. There is no declaration to make and no unit to use.

## Members

| | |
| --- | --- |
| `HasValue` | `True` if it is not `nil` |
| `Value` | the value; raises `EInvalidOpException` if it is `nil` |
| `GetValueOrDefault` | the value, or the zero value of `T` |
| `GetValueOrDefault(X)` | the value, or `X` |

All are read-only. To change a field of a record in a `TPoint?`, assign the whole record.

## Conversions

`T` and `nil` become a `T?` by themselves, and so does a `T?` of a type that converts the same way (`Integer?` to `Double?`). The other way needs a decision about `nil`, so this does not compile:

```pascal
var N: Integer := Age;                // error: use Age ?? 0 or Age.Value
```

A cast, `Integer(Age)`, is `Age.Value`.

`nil` becomes `Null` in a `Variant`; `Null` and `Unassigned` become `nil`.

A chain of `?.` that is cut short gives `nil` where a `T?` is expected, and the default of its type elsewhere:

```pascal
var Total: Integer? := Order?.Total;  // nil without an order
var Sum := Order?.Total;              // an Integer, 0 without an order
```

`if A then nil else 5` and the same in `case` and `match` have the type `Integer?`.

## Operators

- Arithmetic (`+ - * / div mod shl shr and or xor not`) gives a `T?`, `nil` if an operand is `nil`.
- `=` and `<>` give a `Boolean`. `nil = nil` is `True`.
- `< <= > >=` give a `Boolean`, `False` if an operand is `nil`. So `not (A < B)` is not `A >= B`.
- `in` gives a `Boolean`: `nil` is in no set.
- `and` and `or` of `Boolean?` know that `nil` can be either: `nil and False` is `False`, `nil or True` is `True`, otherwise `nil`. Both sides are evaluated. A `Boolean?` is no condition by itself: write `if Flag ?? False then` or `if Flag = True then`.

`match` takes a `T?` and has a branch for `nil`; `case` needs a plain value:

```pascal
var Text := match Age of nil: 'unknown'; 0: 'newborn'; else 'older';
```

## Start value

Every variable of a `T?` starts as `nil`: global and local variables, `Result`, fields and array elements, also in records and in what `New` returns. Memory from `GetMem` has to be cleared, as for strings.

## In the library

`TList<T?>`, `TDictionary<T?, V>` and the default comparers compare the values, strings by their text; `nil` comes before every value. `TValue` has `IsNullable`, `NullableValue` and `MakeNullable`, and `GetNullableInfo` in `TypInfo` finds the type of the value.

`IsNullableType(T)` is a constant, like `IsManagedType(T)`, to choose between branches in generic code.

## Layout

A `T?` is a record of a `Boolean` and the `T`, aligned like `T`: `SizeOf(Integer?)` is 8. It can be passed by value, `const`, `var` and `out`. A `published` property cannot have the type, as with all records.
