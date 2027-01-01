# `NameOf`

`NameOf(X)` is the name of a declaration as a string constant. The compiler checks the name, so renaming the declaration cannot leave a stale text behind. Delphi 13 has it too. Part of `{$mode unleashed}`; a `NameOf` of your own that is in scope keeps its meaning.

```pascal
raise EArgumentException.Create(NameOf(ACustomer));     // 'ACustomer'
const TotalField = NameOf(TOrder.Total);                // 'Total'
NameOf(SysUtils.IntToStr)                               // 'IntToStr'
NameOf(TList<Integer>)                                  // 'TList'
```

The result is the last name, spelled as it is declared and not as it is written in the call. Nothing is evaluated: `NameOf(Order.Customer)` is fine when `Order` is `nil`. Members can be named through the type or through a variable.
