# `match` Statement

Pattern matching with first-match semantics - a superset of `case` for value dispatch. It handles everything `case` does (ordinal labels, ranges) and adds string subjects, a catch-all branch, comma patterns, subject-less condition branches, tuple patterns with wildcards, a fallthrough mode, and an expression form.

Modeswitch: `match`, enabled by default in `{$mode unleashed}`.

## Subject-based matching

```pascal
match x of
  1: writeln('one');
  2: writeln('two');
  3: writeln('three');
end;
```

The subject expression is evaluated once (a plain variable is read where it is compared, as the branches of `match all` may change it), then compared against each branch pattern with `=`. The first matching branch executes; the rest are skipped.

## Catch-all: `_`, `else`, `otherwise`

```pascal
match x of
  1: writeln('one');
  _: writeln('other');
end;

match x of
  1: writeln('one');
else
  writeln('other');
end;
```

`_` is an unconditional catch-all branch; `else` works identically (with the same statements-till-`end` semantics as in `case`), and `otherwise` is a synonym for `else`. Only one catch-all is allowed - a `_:` branch followed by `else` reports `` `_:` already covers unmatched values, drop trailing `else`/`otherwise` ``.

### Indenting the catch-all

The catch-all is a branch like any other, so keep it at label level - one indent inside `match`, not level with the `match` keyword. That way a `begin..end` catch-all closes one indent inside the match's own `end` instead of the two `end`s colliding at the same column:

```pascal
match fn of
  'sin': result := Sin(x);
  'cos': result := Cos(x);
  else begin
    log(fn);
    result := 0;
  end;
end;
```

## String matching

```pascal
match s of
  'hello': writeln('greeting');
  'bye':   writeln('farewell');
  _:       writeln('unknown');
end;
```

Strings work as both subject and patterns - the dispatch `case` classically could not do.

## Comma-separated patterns

```pascal
match x of
  1, 2, 3: writeln('small');
  4, 5, 6: writeln('medium');
  _:       writeln('big');
end;
```

Comma-separated patterns are OR'd. `_` may appear as the **last** element of a comma list; the branch then collapses to catch-all, and the explicit values before the `_` stay purely as documentation:

```pascal
match s of
  'x':         writeln('hit x');
  'w', 'a', _: writeln('w, a, or anything else');
end;
```

`_` anywhere else in the list is rejected (`` `_` must be the last pattern in a `match` branch ``) - values after a `_` would be unreachable.

## Range patterns

```pascal
match x of
  1..10:   writeln('low');
  11..100: writeln('mid');
  _:       writeln('other');
end;
```

`lo..hi` matches when the subject is `>= lo` and `<= hi`; a bound sitting at the subject type's natural minimum or maximum drops the always-true half of the check. Ranges combine freely with comma patterns:

```pascal
match x of
  1..3, 7, 9..10: writeln('picked');
  _:              writeln('skipped');
end;
```

## Comparisons

```pascal
var Grade := match Score of
  >= 90: 'A';
  >= 80: 'B';
  < 0, > 100: 'invalid';
  else 'C';
```

A pattern may start with `<`, `<=`, `>`, `>=` or `<>`.

## Types

```pascal
match Shape of
  nil: writeln('nothing');
  TCircle var C: writeln('radius ', C.Radius);
  TSquare: writeln('square');
  _: writeln(Shape.ClassName);
end;
```

When the subject is an object or an interface, a class or interface type as the pattern tests it as `is` does. `var` names the object as that type inside the branch; see [type patterns](type-patterns.md).

## Members

```pascal
match Shape of
  TCircle (Radius: > 100): 'big circle';
  TCircle (Radius: var R) when R > 50: 'circle ' + R.ToString;
  TRect (Width: 1..10, Height: 1..10): 'small';
  else 'other';

match Point of
  (X: 0, Y: 0): 'origin';
  (X: 0): 'on the Y axis';
  else 'somewhere';
```

Fields and properties of the subject, with a type in front of them for an object and without one for a record; see [type patterns](type-patterns.md#members-x-is-t-name-pattern).

## Guards: `when`

```pascal
match Order of
  TExport var E when E.Weight > 30: Fee := 50000;
  TExport: Fee := 30000;
  _ when IsHoliday: Fee := 5000;
  _: Fee := 3000;
end;
```

A condition after the patterns; the branch is taken only if both hold. `_ when ...` is an ordinary branch, not the catch-all. Guards are for the subject-based form.

## Condition-based matching (no `of`)

```pascal
match
  x > 100: writeln('big');
  x > 10:  writeln('medium');
  x > 0:   writeln('small');
  _:       writeln('non-positive');
end;
```

Without `of` there is no subject - each branch is a boolean expression, and the first true one executes. This is the structured replacement for an `if / else if` ladder.

## Fallthrough: `match all`

```pascal
match all x of
  5: writeln('five');
  5: writeln('also five');
  3: writeln('three');
  _: writeln('always');
end;
```

`match all` executes **every** matching branch, not just the first (the catch-all matches always). Lowered to independent if-statements inside a `repeat..until true` shell.

### `leave`

```pascal
match all x of
  5: begin writeln('five'); leave; end;
  5: writeln('not reached');
  _: writeln('not reached');
end;
```

`leave` exits the `match all` block early.

## Tuple patterns with `_` wildcards

```pascal
match p of
  (0, 0): writeln('origin');
  (0, _): writeln('on Y axis');
  (_, 0): writeln('on X axis');
  _:      writeln('other');
end;
```

Available in subject-based mode when the subject is a tuple. `_` inside a tuple pattern skips that field; every non-wildcard field is compared with `=` and the results are AND'd. `(_, _)` matches any tuple of that shape.

## Match as expression

```pascal
var s := match x of
  1: 'one';
  2: 'two';
  _: 'other';
end;

var lbl := match
  x > 100: 'big';
  x > 10:  'medium';
  _:       'small';
end;
```

Each branch yields a value; the result type unifies across branches with the same promotion rules as [if-expressions](statement-expressions.md). Both the subject-based and the condition-based form work.

The expression closes with `end`, unless its last branch is `else` or `otherwise`: the value behind it ends the match, as in a `case` expression. An `end` there would be the one of the block around it:

```pascal
s := match x of
  1: 'one';
  2: 'two';
  else 'other';
```

A match expression must be exhaustive. Over an enumeration or a Boolean the catch-all can be left out when every value has a branch without a guard; the compiler names the ones that are missing, so a value added to the type later is found everywhere:

```pascal
var Name := match Color of
  clRed: 'red';
  clGreen, clBlue: 'cold';
end;
// `match` expression has no branch for clBlack; add one, or `_:`
```

Any other subject needs a `_` / `else` / `otherwise` branch: `` `match` expression needs `_:`, `else` or `otherwise` to cover unmatched values ``. A value outside the type, which only a cast can give, is a range error (`ERangeError`).

## Not supported

- Comparisons and types inside a tuple pattern.
- Binding anything but an object or interface to a name.

## Demo

```pascal
program match_demo;

{$mode unleashed}

function describe(p: (integer, integer)): string;
begin
  result := match p of
    (0, 0): 'origin';
    (0, _): 'on Y axis';
    (_, 0): 'on X axis';
    _: 'in the field';
  end;
end;

begin
  // condition-based match as an expression
  for var i := 1 to 15 do begin
    var line := match
      (i mod 15) = 0: 'FizzBuzz';
      (i mod 3) = 0: 'Fizz';
      (i mod 5) = 0: 'Buzz';
      _: $'{i}';
    end;
    write(line, ' ');
  end;
  writeln;

  // string dispatch with comma patterns
  for var cmd in ['start', 'help', 'quit'] do
    match cmd of
      'start', 'run': writeln('starting');
      'stop', 'quit': writeln('stopping');
      _: writeln($'unknown command "{cmd}"');
    end;

  // tuple patterns with wildcards
  writeln(describe((0, 5)), ' / ', describe((3, 4)));
  {$ifdef WINDOWS}readln;{$endif}
end.
```

Output:

```
1 2 Fizz 4 Buzz Fizz 7 8 Fizz Buzz 11 Fizz 13 14 FizzBuzz
starting
unknown command "help"
stopping
on Y axis / in the field
```
