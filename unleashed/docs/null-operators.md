# `?.`, `?[`, `??` and `??=`

Work with a value that may be `nil` without writing the test for it. Part of `{$mode unleashed}`, no modeswitch of its own.

```pascal
var City := Order?.Customer?.City ?? 'unknown';
FCache ??= TCache.Create;
OnChange?.(Self);
```

## `?.` and `?[`

`A?.B` evaluates `A` once. If it is `nil`, the rest of the chain is skipped: no member is read, no method is called, no argument is evaluated. The value is then the default of the chain's type (`nil`, `0`, `''`, `False`).

`A` can be a class, interface, pointer, class reference, dynamic array, procedural value or a [nullable type](nullable.md) such as `TPoint?`. Anything else, a plain record or string for instance, is an error, as it is never `nil`.

```pascal
Order?.Save;                 // a call without a result
Order?.Note := 'late';       // an assignment: the right side is evaluated only if Order is there
Names?[0];                   // an element, or a default array property
OnClick?.(Self);             // an event; OnClick?.Invoke(Self) is the same
```

Unlike C#, the type does not become nullable by itself: `Order?.Total` is an `Integer`, and `0` when there is no order. Use `??` to tell the two apart, or assign it to an `Integer?`, which is `nil` then.

## `??`

`A ?? B` is `A`, or `B` if `A` is `nil`. `B` is evaluated only then. After a chain, `??` gives the value for a chain that was cut short, for any type:

```pascal
Order?.Total ?? -1           // -1 only when there is no order; a total of 0 stays 0
Customer?.Name ?? '(none)'   // an empty name stays empty
```

Without a chain the left side must be able to be `nil`; a plain string or number on the left is an error.

`??` binds looser than `+` and `or`, tighter than comparisons, and groups from the right: `A ?? B ?? C = D` is `(A ?? (B ?? C)) = D`. The right side may be a `raise`:

```pascal
var Customer := Find(Id) ?? raise ENotFound.Create('customer');
```

## `??=`

`A ??= B` assigns `B` only if `A` is `nil`. `A` may be a variable, field, array element or property; the parts of it are evaluated once.

## Not supported

- `@A?.B`, and passing `A?.B` to a `var` parameter: it is a value, not a place.
- `+=` and the other compound assignments after `?.`.
