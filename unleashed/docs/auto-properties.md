# Auto-Properties

A property declared with a type but no `read` / `write` clause makes the compiler synthesize a hidden backing field and bind the property straight to it (`read FName write FName`). No getter / setter method is generated - the property reads and writes the field directly, so the result is identical to a hand-written field-backed property with zero runtime overhead.

Modeswitch: `autoproperties`, enabled by default in `{$mode unleashed}`.

## Basic use

```pascal
type
  TPerson = class
    property name: string;       // -> strict private Fname; read Fname write Fname
    property id: integer;        // -> strict private Fid;   read Fid  write Fid
  end;
```

Each accessor-less property gets a backing field named `F` + the property name. The field is a real `strict private` member, so methods of the declaring type use it by name:

```pascal
constructor TPerson.Create(anId: integer);
begin
  Fid := anId;                   // backing field reachable from methods
end;
```

## Fields with an initial value, and `property Name;`

A field declared in the class can be given its initial value, and the property of a field named `F` + the property name needs nothing but its name:

```pascal
type
  TPerson = class
  private
    FAge: Integer := 0;
    FName: string := 'none';
    FRate: Double;
    procedure SetRate(const AValue: Double);
  public
    property Age;                   // property Age: Integer read FAge write FAge;
    property Name; readonly;        // property Name: string read FName;
    property Rate write SetRate;    // property Rate: Double read FRate write SetRate;
  end;
```

- The type comes from the field. The field has to be declared before the property, in the same type.
- `property Age write SetAge;` reads the field; `property Age read GetAge;` is read-only, as it looks.
- `property Age: Integer;` uses `FAge` too when the type has one of the same type, instead of making it.
- An inherited property written without a type is still the inherited one shown again, as in Delphi. When the class has a field of that name as well, the compiler warns that the field is not used.
- `property Text; override;` says that the inherited one is meant: it is an error when there is none, where `property Text;` would take the field `FText`, and there is no warning about a field. It goes with the rest of the declaration, `property Width default 100; override;`, but not with a type: that is a new property. Not required, so that Delphi code stays as it is.
- Records have the short properties, but no initial values; class properties take the `class var`.

The initial value follows the rules of the next section but one. `=` is accepted for `:=` and the other way round, here and in `property Port: Integer := 8080;`.

## Backing-field name prefix

The default prefix is `F`. With camelCase property names that can read awkwardly (`Fenabled`), so the prefix is configurable:

- `{$autopropprefix _}` - directive; sets the prefix for properties declared after it (the field for `enabled` becomes `_enabled`).
- `--autopropprefix=_` - command-line option (also usable in `fpc.cfg`) setting the default for the whole compilation.

The prefix may be several characters (`{$autopropprefix fld_}` makes `fld_enabled`) and its case is kept as written; it must combine with the property name into a valid identifier. The field stays `strict private` regardless of the prefix.

## `readonly` / `writeonly`

Narrow the access with a directive after the property's terminating semicolon - the same shape as a procedure directive (`function foo: integer; stdcall;`):

```pascal
property id: integer; readonly;    // -> read Fid only  (no write)
property tag: string; writeonly;   // -> write Ftag only (no read)
```

- no directive - both `read` and `write`
- `readonly` - only `read`
- `writeonly` - only `write`

The semicolon before the directive is mandatory. The backing field is created regardless - a `readonly` property is still writable through its field from inside the class; from outside, only the chosen direction exists. Assigning to a `readonly` property reports `Cannot assign to read-only property "X"`, reading a `writeonly` one reports the standard no-read-accessor error.

`readonly` and `writeonly` are **soft keywords**: recognized only right after an accessor-less property's semicolon, ordinary identifiers everywhere else - existing code using the names keeps compiling.

## Field initializers

A `= constexpr` after the type seeds the backing field at construction:

```pascal
type
  TConfig = class
    property host: string = 'localhost';
    property port: integer = 8080;
    property tag: string = 'x'; readonly; // combines with the directive
  end;
```

The value must be a compile-time constant. It is assigned where the instance is made, in `NewInstance`, **before** any constructor body runs, so a constructor can override it:

```pascal
constructor TConfig.Create(aPort: integer);
begin
  Fport := aPort; // wins over the = 8080 default
end;
```

It is set once, whichever constructor is called: one of the class, one it inherits, through a class reference, or one that calls another. The compiler overrides `NewInstance` for it in a class without one of its own; in one that has, the values are set after its body. Initial values of a base class and of a descendant are both applied. An old-style `object` has them set by its constructors.

### `default` and `stored`

What a stream leaves out has to be what a new instance has. So the two follow each other:

- The initial value of a field is the `default` of a property read straight from it, written `read FAge` or not: `FAge: Integer := 7;` and `property Age;` is `default 7`. A value the property's RTTI has no room for (a text, a large `Int64`, `0.1`) makes it `nodefault`: always written, so that an emptied text does not come back as the initial one.
- `property Age default 5;` gives its field the initial value 5 when the field has none. Unlike Delphi, where the constructor has to. This is for the short properties and those that make their field; `property Age: Integer read FAge write FAge default 5;` is as in Delphi.
- A `default` other than the initial value is a warning: that value would be lost.
- `nodefault` and `stored` stay as written. A field set to another value in a constructor still needs its property's `default` or `nodefault`.

Initializers apply to instance properties of classes and objects only - not to records, class properties, indexed properties, or properties with an explicit `read` / `write`.

## Class properties

A `class property` synthesizes a `class var` backing field, shared by all instances:

```pascal
type
  TRegistry = class
    class property count: integer; // -> class var Fcount; read/write Fcount
  end;

TRegistry.count += 1;
```

## Records

Advanced records support auto-properties too; the backing field is an ordinary record field:

```pascal
type
  TWidget = record
    property tag: string;
    property size: integer;
  end;
```

## Published properties and RTTI

The property binds directly to a field, so a `published` auto-property is RTTI-complete - `TypInfo` routines behave exactly as for a hand-written field-backed published property:

```pascal
type
  TCfg = class(TPersistent)
  published
    property host: string;
    property port: integer;
  end;

SetStrProp(c, 'host', 'abc');
SetOrdProp(c, 'port', 42);
// GetStrProp / GetOrdProp read them back
```

## Trigger condition

Synthesis fires only when a property has a type **and** neither `read` nor `write`. Anything else keeps its classic behavior:

- `property x: T read getX;` - explicit accessor, no synthesis.
- `property x;` (no type) - the inherited property shown again, or the one of the field `Fx`; no synthesis.

Without the modeswitch a bare typed property is rejected the classic way (a `read` or `write` specifier is expected).

## Errors

| Situation | Message |
|---|---|
| `readonly` and `writeonly` together | `Property cannot be both "readonly" and "writeonly"` |
| Bare indexed property (`property items[i: integer]: T;`) | `Indexed property requires an explicit "read" or "write" accessor` |
| The backing-field name already exists in the type | `Cannot synthesize backing field "Fname": a member with that name already exists` |
| Assignment to a `readonly` property | `Cannot assign to read-only property "X"` |
| Non-constant initializer | `Property initializer must be a constant expression` |
| `property Age;` without an inherited property or a field `FAge` | `No inherited property "Age" and no field "FAge" declared before it in this type` |
| `property Age; override;` without an inherited property | `There is no property in an ancestor to be overridden: "Age"` |
| `property Age: Integer; override;` | `Property "Age" is a new one: it can not have a type and "override"` |
| `property Age: Integer;` and `FAge` of another type | `Property "Age" and its field "FAge" are of different types` |
| An initial value for a class variable or a field of a record | `Only an instance field of a class or object can have an initial value` |
| Initializer where no field is synthesized (explicit accessor, indexed, record) | `Property initializer requires an accessor-less property in a class or object` |

## Limitations

- Indexed properties cannot be auto-backed - they need explicit accessors.
- Initializers: instance properties of classes and objects only.

## Demo

```pascal
program auto_prop_demo;

{$mode unleashed}

type
  TConfig = class
    property host: string = 'localhost';
    property port: integer = 8080;
    property hits: integer; readonly;
    procedure bump;
  end;

  TCounter = class
    class property total: integer; // class var backing field, shared
  end;

procedure TConfig.bump;
begin
  inc(Fhits); // the strict private backing field is reachable from methods
end;

begin
  var cfg := TConfig.Create; // synthesized constructor applies the defaults
  writeln($'{cfg.host}:{cfg.port}');
  cfg.port := 9090;
  cfg.bump;
  cfg.bump;
  writeln($'{cfg.host}:{cfg.port} hits={cfg.hits}');
  cfg.Free;

  TCounter.total := 3;
  TCounter.total += 2;
  writeln($'class-level total: {TCounter.total}');
  {$ifdef WINDOWS}readln;{$endif}
end.
```

Output:

```
localhost:8080
localhost:9090 hits=2
class-level total: 5
```
