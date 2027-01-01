# Collection expressions: `[1, 2, 3]`

A list, a dictionary or an array with its elements. Part of `{$mode unleashed}`.

```pascal
var Ids: TList<Integer> := [1, 2, 3];
var All: TArray<Integer> := [0, ..Ids, 99];
var Ports: TDictionary<string, Integer> := ['http': 80, 'https': 443];
ListBox.Items.AddStrings(['a', 'b']);
```

The type comes from where the brackets go: a declared variable, an assignment, a parameter that is an array, a result. For a class the object is created with its constructor without parameters, and the elements are added with `Add` or `AddRange`; the variable owns it like any object that was created with `Create`. `autofree` frees it at the end of the scope:

```pascal
var Ids: TList<Integer> := autofree [1, 2, 3];
```

`..A` puts all elements of an array or a collection in that place. `[..A]` is a copy of `A`. Brackets inside of brackets create the inner lists: `var L: TObjectList<TStringList> := [['a', 'b'], ['c']]`.

Without a type, `var A := [1, 2, 3]` is an array as before, and `[1, 2, 3]` behind `in` is a set.

## Limits

- The class needs a method `Add` with one parameter, or with two for `Key: Value`. Queues and stacks have none.
- An assignment to a variable that has an object already does not free that object, as with `Create`.
- If an element raises an exception, the new object is freed and the exception goes on. Objects that are elements are added one by one as they are created, so a list that owns them, such as `TObjectList<T>`, frees those before. A list that does not own them leaves them, as `Add` would.
