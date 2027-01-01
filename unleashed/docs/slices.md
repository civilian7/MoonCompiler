# Slices and indexes from the end: `A[1..3]`, `A[^1]`

Part of `{$mode unleashed}`, for dynamic arrays and strings; an index from the end also works for a list.

| Form | Meaning |
|---|---|
| `A[^1]` | the last element, `A[^2]` the one before it |
| `A[1..3]` | the elements 1, 2 and 3 |
| `A[2..]` | from element 2 to the end |
| `A[..3]` | up to and including element 3 |
| `A[^3..]`, `A[..^2]` | the last three; all but the last |

```pascal
Writeln(Lines[^1]);
List[^1] := 8;
var Middle := Values[1..^2];
var Ext := FileName[^4..];
```

Both ends belong to the slice, as in every range of Pascal: `A[1..3]` has three elements. The indexes are those of the value, so strings count from 1. A part that is outside of the value is left out, as with `Copy`; an index from the end that does not exist is an ordinary range error.

A slice is a copy. Where it goes to an open array parameter or is read by `for ... in`, nothing is copied. A slice of a static array can only be used in these two places.

## Limits

- What is in front of the bracket has to be a variable or a property: it is used twice. Store the result of a call in a variable first.
- Behind `^` in brackets there is a number or a parenthesis, `A[^(N + 1)]`. `[^C]` stays the control character.
