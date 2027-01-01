# Exception filters `on E: T when Condition do`

A handler that is used only if a condition holds. Part of `{$mode unleashed}`.

```pascal
try
  Save;
except
  on E: EDatabaseError when E.Code = 1205 do Retry;
  on E: EDatabaseError when E.Code in [2601, 2627] do ShowDuplicate(E);
  on E: EAbort do ;
end;
```

The handlers are tested from the top. If the class fits but the condition is `False`, the next handler is tried; if there is none the `else` part runs, and without one the exception goes on to the next `try`.

The condition can use `E` and everything else that is visible. `raise` without an operand raises the same exception again in the body, as in every handler. It works in a `try` expression too.

`when` is a word with this meaning only after the type of a handler; it stays an ordinary name elsewhere.

## Several types

```pascal
except
  on EFileNotFound, EPathNotFound do UseDefaults;
  on E: EConvertError, ERangeError do ShowError(E.Message);
end;
```

One handler for all of the types. `E` has the type of their nearest common ancestor. A condition behind `when` is for all of them.

## Order

Unlike a filter in C#, the condition is tested after the `finally` parts between the `raise` and this `try` have run.
