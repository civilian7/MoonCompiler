#!/usr/bin/env python3
"""Check --diagnostics=json: one valid JSON object per line, codes, positions, args, candidates, summary,
and an unchanged text mode (doc/COMPILER_DIAGNOSTICS_JSON.md)."""
from pathlib import Path
import argparse
import json
import subprocess

UNIT = '''unit U;
interface
type
  TFoo = class
    procedure Bar;
  end;
implementation
procedure TFoo.Bar;
begin
end;
end.
'''

PROGRAM = '''program P;
uses U;
var
  S: string;
  Foo: TFoo;
  Count: Integer;
begin
  Foo.Bra;
  Writeln(Cuont);
  S := 1;
  Writeln('café "quoted" \\ back');
end.
'''


def main():
    ap = argparse.ArgumentParser(__doc__)
    ap.add_argument('--compiler', type=Path, required=True)
    ap.add_argument('--config', type=Path)
    ap.add_argument('--results', type=Path, required=True)
    args = ap.parse_args()
    work = args.results.resolve()
    work.mkdir(parents=True, exist_ok=False)
    (work/'U.pas').write_text(UNIT, encoding='utf-8')
    (work/'P.dpr').write_text(PROGRAM, encoding='utf-8')
    common = [str(args.compiler.resolve())]
    if args.config:
        common += ['-n', '@'+str(args.config.resolve())]
    common += ['-FU'+str(work), '-FE'+str(work)]

    def run(extra):
        p = subprocess.run(common+extra+['P.dpr'], cwd=work, capture_output=True, timeout=300)
        return p.returncode, p.stdout.decode('utf-8', errors='replace')

    code, out = run(['--diagnostics=json', '-B'])
    (work/'json.log').write_text(out, encoding='utf-8')
    rows = [json.loads(line) for line in out.splitlines() if line.strip()]
    assert code != 0, 'the program has errors'
    assert all(r['kind'] in ('fatal', 'error', 'warning', 'note', 'hint', 'info', 'summary') for r in rows)
    errors = [r for r in rows if r['kind'] == 'error']
    by_code = {r.get('code'): r for r in errors}

    member = by_code[5038]
    assert member['file'] == 'P.dpr' and member['line'] == 8 and member['column'] == 7, member
    assert member['args'] == ['Bra'] and member['symbol'] == 'Bra', member
    assert member['type'] == 'TFoo' and member['candidates'][0] == 'Bar', member
    assert Path(member['path']).name == 'P.dpr', member

    missing = by_code[5000]
    assert missing['line'] == 9 and missing['symbol'] == 'Cuont' and missing['candidates'][0] == 'Count', missing

    types = by_code[4001]
    assert types['line'] == 10 and len(types['args']) == 2 and types['args'][1] == 'UnicodeString', types
    assert '(4001)' not in types['message'], 'the number is in "code", not in the text'

    summary = rows[-1]
    assert summary['kind'] == 'summary' and summary['exitCode'] == code, summary
    assert summary['errors'] >= 3, summary
    assert sum(r['kind'] == 'summary' for r in rows) == 1

    # text mode: no JSON, the usual "file(line,col) Error: ..." lines
    code, out = run(['-B'])
    (work/'text.log').write_text(out, encoding='utf-8')
    assert code != 0 and not any(line.startswith('{') for line in out.splitlines()), out
    assert 'P.dpr(8,7) Error: ' in out, out

    # --diagnostics=text after json: the last one counts; an unknown value is refused
    code, out = run(['--diagnostics=json', '--diagnostics=text', '-B'])
    assert not any(line.startswith('{') for line in out.splitlines()), out
    code, out = run(['--diagnostics=xml'])
    assert code != 0 and 'diagnostics=xml' in out, out
    print('DIAGNOSTICS_JSON_PASS', len(rows))


if __name__ == '__main__':
    main()
