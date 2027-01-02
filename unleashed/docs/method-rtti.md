# RTTI of methods only where it is used

The extended RTTI of a class lists its public methods with their addresses. Taken as references, they keep nearly every method of every class of a library in each program that touches it.

With the internal linker on x86_64-win64 the entries of methods that are not published are followed only in a program that reads them:

| The program | The entries |
|---|---|
| reads the RTTI of methods (below) | stay, and the methods with them |
| does not read it | are cut out of the tables; a method stays only when something calls it |
| is linked with the package that holds `TypInfo` | stay: another module may read them |
| is compiled with `-XN` | are cut out, whatever the program reads |

Published methods always stay: forms connect their events by name.

No option is needed. The unit that reads the lists declares a variable and sets it wherever a list of methods is given out:

```pascal
var
  MethodRttiUsed: Boolean; public name 'FPC_METHOD_RTTI_USED';
```

When the code that sets it is linked in, the program reads the RTTI of methods. Without such a variable in the program nothing is left out.

## How it works

The compiler puts a mark (a relocation that changes nothing) before and after each entry, and two at the place where the number of entries is. A table whose entries are cut has that number lowered; what reads it needs no change.

## `-XN`

For a program that links a reader it never runs, or one that does without the answer: `TRttiType.GetMethods` and `GetMethod` then find published methods only.
