# Named arguments `Draw(Title := 'x', Height := 5)`

Names the parameter an argument is for. Part of `{$mode unleashed}`.

```pascal
procedure Draw(const Title: string; Width: Integer = 10; Height: Integer = 20);

Draw('a', Height := 5);               // Width is 10
Draw(Height := 5, Title := 'b');      // in any order
TForm1.Create(AOwner := nil);
```

Arguments without a name come first and go by position. After the first name all arguments have one. A parameter that is left out needs a default value, which need not be at the end of the list.

It works for routines, methods, constructors, `inherited` calls, procedure variables and function references; for the last two the names are those of the type. The names are part of the interface of a routine then: renaming a parameter breaks the calls that use it.

## Overloads

Only the overloads that have all the names, and a default value for everything left out, take part. Among them the types of the arguments decide, then the smaller number of default values.

A method is looked up by the names of the declaration in its class, then by those of the ancestors.

## Not supported

Finding the type parameters of a generic routine (`Gen<Integer>(N := 1)` works, `Gen(N := 1)` does not), array properties, and the built-in routines such as `WriteLn`.

The order in which arguments are evaluated is undefined, as it is without names.
