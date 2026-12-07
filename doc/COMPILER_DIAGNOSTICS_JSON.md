# Diagnostics as JSON

`--diagnostics=json` makes the compiler write every message as one JSON object
per line (JSON Lines), for tools and AI agents that act on the messages without
parsing English text. `--diagnostics=text` (the default) keeps the usual lines;
their text is unchanged by this option.

```
ppcx64 --diagnostics=json Project.dpr
```

## Message objects

| Member | Always | Meaning |
|---|---|---|
| `kind` | yes | `fatal`, `error`, `warning`, `note`, `hint`, `info` (a warning, note or hint turned into an error by `-Sew`/`-Sen`/`-Seh` is `error`) |
| `code` | when numbered | the message number (`5038`); stable, the same as `(5038)` in text mode with `-vq` |
| `message` | yes | the message text, as in text mode without the number |
| `file` | with a position | the source file name |
| `path` | with a position, source available | the full path of the source |
| `line`, `column` | with a position | 1-based |
| `unit` | when compiling a unit | the module's name |
| `args` | messages with arguments | the values put into the text, in order: `5038` `["Bra"]`, `4001` `["ShortInt","UnicodeString"]` (got, expected) |

What the compiler knows about some messages:

| Code | Members | Meaning |
|---|---|---|
| `5000` identifier not found | `symbol`, `candidates` | names in scope at most a few edits away (insert, delete, change, swap), nearest first, at most 5 |
| `5038` no member | `symbol`, `type`, `candidates` | the class or record searched (with its ancestors) and its near member names |

The verbosity switches (`-v...`) choose which messages are written, as in text
mode. Messages go where text mode sends them (standard output, `-ve` standard
error, a redirect file).

## Summary

The last line sums the run up, also when the compilation failed:

```
{"kind":"summary","exitCode":1,"errors":2,"warnings":0,"notes":0,"hints":0,"lines":7281}
```

## Example

```
{"kind":"info","code":3104,"message":"Compiling P.dpr","unit":"PROGRAM"}
{"kind":"error","code":5038,"message":"Identifier idents no member \"Bra\"","file":"P.dpr","path":"C:\\work\\P.dpr","line":5,"column":7,"unit":"P","args":["Bra"],"symbol":"Bra","type":"TFoo","candidates":["Bar"]}
{"kind":"error","code":5000,"message":"Identifier not found \"Cuont\"","file":"P.dpr","path":"C:\\work\\P.dpr","line":6,"column":11,"unit":"P","args":["Cuont"],"symbol":"Cuont","candidates":["Count"]}
{"kind":"summary","exitCode":1,"errors":4,"warnings":0,"notes":0,"hints":0,"lines":7281}
```

Output written outside the message system (`-i` information, the help text, an
external assembler's or linker's own output) is not JSON.

The gate is
[`diagnostics_json_gate.py`](../qualification/build-driver/diagnostics_json_gate.py).
