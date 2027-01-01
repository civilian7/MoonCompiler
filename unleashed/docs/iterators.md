# Iterator functions: `yield`

A function that returns `IEnumerable<T>` and gives its elements one by one with `yield`. Part of `{$mode unleashed}`; the types are in the unit `objpas`, which needs no `uses`.

```pascal
function Lines(const FileName: string): IEnumerable<string>;
begin
  var Reader := TStreamReader.Create(FileName);
  try
    while not Reader.EndOfStream do
      yield Reader.ReadLine;
  finally
    Reader.Free;
  end;
end;

for var Line in Lines('big.log') do
  if Line.Contains('ERROR') then
    Break;
```

Nothing is collected: the body runs up to the next `yield` each time the loop asks for an element. Here the file is read up to the first error only, and `Break` closes it.

| In the body | Meaning |
|---|---|
| `yield Value` | the next element; the body goes on behind it when the next one is asked for |
| `Exit` | the end of the sequence, as the `end` of the body is |
| `Result`, `Exit(Value)` | an error: the result is the whole sequence |

The result can also be `IEnumerator<T>`, for the `GetEnumerator` of your own class.

## When the code runs

The call stores the parameters and returns. The body starts with the first element, so an exception in it, also one for a wrong parameter, comes out of the `for` loop and not out of the call. To check parameters at the call, do it in an ordinary function that returns the iterator.

Each `for` loop over the same `IEnumerable<T>` starts from the beginning with the parameters of the call, and two loops can read it at the same time. A record method works on a copy of the record as it was at the call; a method of a class uses the object, which has to exist as long as the sequence is read.

## `try`

`yield` can be in the `try` part of `try..finally`, in an `autofree` scope and behind a `defer`. The cleanup runs when the body leaves that part, when an exception passes it, and when the reader stops early: the iterator is released behind the loop, also after `Break`.

It cannot be inside `try..except` or a `finally` part. Read the value there and `yield` it behind the `end`:

```pascal
var Value := try StrToInt(S) except -1;
yield Value;
```

## Limits

- No `var`, `out`, untyped and open array parameters: what they refer to is gone when the body runs. Use `const` or `TArray<T>`.
- No nested routines in an iterator, and no `yield` in a nested routine or an anonymous function. Lambdas inside an iterator are possible.
- `yield` is a word with this meaning only at the start of a statement; elsewhere it stays an ordinary name.

## Cost

One object per call, and one more for each further loop over the same sequence. An element costs the calls of `MoveNext` and `GetCurrent` through the interface, a few nanoseconds. Variables that live across a `yield` are fields of that object. An unmanaged inline variable that is used between two `yield` only stays in a register, so declare such variables where they are used and not in the `var` section. A `try..finally` around a `yield` adds a call per element.

Where the elements are in memory anyway, return the array or the list.
