"""Check the relocation facts in the header of Win64 images: a package or
library with nothing to relocate can be loaded at any address, one linked
without its relocations only where it was linked for; with and without a
separate debug file (-Xg, which lays the image out twice).

python -I run_gate.py --compiler <ppcx64> --config <cfg> --output <new folder>"""

import argparse
from pathlib import Path
import struct
import subprocess
import sys

STRIPPED = 0x0001
HERE = Path(__file__).resolve().parent

PLAIN = '''unit PlainU;
interface
function Two(A: Integer): Integer;
implementation
function Two(A: Integer): Integer;
begin
  Result := A * 2;
end;
end.
'''
PLACED = '''unit PlacedU;
interface
function Two(A: Integer): Integer;
const
  TwoAt: function(A: Integer): Integer = @Two;
var
  Seen: Integer;
  SeenAt: ^Integer = @Seen;
implementation
function Two(A: Integer): Integer;
begin
  Result := A * 2;
end;
end.
'''


def header(path):
    data = path.read_bytes()
    pe = struct.unpack_from('<I', data, 60)[0]
    flags = struct.unpack_from('<H', data, pe + 22)[0]
    dll_flags = struct.unpack_from('<H', data, pe + 24 + 70)[0]
    table = struct.unpack_from('<I', data, pe + 24 + 112 + 5 * 8 + 4)[0]
    return bool(flags & STRIPPED), table > 0, dll_flags


class Gate:
    def __init__(self, compiler, config, output):
        self.compiler, self.config, self.output = compiler, config, output
        self.cases, self.failures = 0, []

    def compile(self, work, source, *options):
        done = subprocess.run([str(self.compiler), '-n', '@' + str(self.config), '-Mdelphi', '-vew', '-Fu.', '-Fp.',
                               '-FE.', '-FU.', *options, source], cwd=work, capture_output=True, timeout=180)
        log = (done.stdout + done.stderr).decode(errors='replace')
        if done.returncode != 0:
            raise RuntimeError(f'{work.name}/{source}: {log[-900:]}')

    def check(self, name, got, expected):
        self.cases += 1
        if got == expected:
            print(f'PASS {name}')
        else:
            self.failures.append(f'{name}: got {got}, expected {expected}')

    def folder(self, name, files):
        work = self.output / name
        work.mkdir(parents=True)
        for file, text in files.items():
            (work / file).write_text(text, encoding='utf-8')
        return work

    def load(self, library, *taken):
        ran = subprocess.run([sys.executable, '-I', str(HERE / 'load.py'), str(library), str(library.parent), *taken],
                             capture_output=True, timeout=60)
        return ran.stdout.decode().strip() or ran.stderr.decode()[-300:]


def libraries(gate, debug):
    kind = '-Xg' if debug else 'plain'
    extra = ['-gw', '-Xg'] if debug else []
    files = {'rtlpkg.dpk': 'package rtlpkg;\ncontains\n  system;\nend.\n', 'PlainU.pas': PLAIN, 'PlacedU.pas': PLACED}
    work = gate.folder('libraries' + ('-debug' if debug else ''), files)
    gate.compile(work, 'rtlpkg.dpk', '-WB110000000')
    # (package, unit, options, directive, stripped, table, DllCharacteristics, loaded at a taken address)
    table = [
        ('Plain', 'PlainU', [], '', False, False, 0, 'moved'),
        ('Placed', 'PlacedU', [], '', False, True, 0, 'moved'),
        # -WN: nobody noted down what is to be relocated
        ('PlainFixed', 'PlainU', ['-WN'], '', True, False, 0, 'error 487'),
        ('PlacedFixed', 'PlacedU', ['-WN'], '', True, False, 0, 'error 487'),
        # DYNAMIC_BASE, NX_COMPAT
        ('PlainAslr', 'PlainU', [], '{$SETPEOPTFLAGS $140}', False, False, 0x140, 'moved'),
        ('PlacedAslr', 'PlacedU', [], '{$SETPEOPTFLAGS $140}', False, True, 0x140, 'moved')]
    for unit in ('PlainU', 'PlacedU'):
        gate.compile(work, unit + '.pas', *(['-gw'] if debug else []))
    for name, unit, options, directive, stripped, has_table, dll_flags, taken in table:
        (work / (name + '.dpk')).write_text(
            f'package {name};\n{directive}\nrequires\n  rtlpkg;\ncontains\n  {unit};\nend.\n', encoding='utf-8')
        gate.compile(work, name + '.dpk', '-WB130000000', *extra, *options)
        library = work / (name + '.fpl')
        gate.check(f'{kind} {name} header', header(library), (stripped, has_table, dll_flags))
        gate.check(f'{kind} {name} address taken', gate.load(library, 'taken'), taken)
        if not dll_flags:
            gate.check(f'{kind} {name} address free', gate.load(library), 'in place')
        if debug:
            gate.check(f'{kind} {name} debug file', (work / (name + '.dbg')).is_file(), True)


def programs(gate, debug):
    kind = '-Xg' if debug else 'plain'
    extra = ['-gw', '-Xg'] if debug else []
    text = ('program Main;\n{$apptype console}\nuses PlacedU;\nbegin\n  Seen := 5;\n'
            '  WriteLn(TwoAt(4), SeenAt^);\nend.\n')
    # a program is linked without relocations unless asked for (-WR)
    for name, options, stripped, has_table in (('program', [], True, False), ('program-WR', ['-WR'], False, True)):
        work = gate.folder(name + ('-debug' if debug else ''), {'PlacedU.pas': PLACED, 'Main.pas': text})
        gate.compile(work, 'Main.pas', *extra, *options)
        gate.check(f'{kind} {name} header', header(work / 'Main.exe'), (stripped, has_table, 0))
        ran = subprocess.run([str(work / 'Main.exe')], capture_output=True, timeout=60)
        gate.check(f'{kind} {name} runs', ran.stdout.decode().split(), ['85'])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--compiler', type=Path, required=True)
    parser.add_argument('--config', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    if args.output.exists():
        parser.error(f'output already exists: {args.output}')
    gate = Gate(args.compiler.resolve(), args.config.resolve(), args.output.resolve())
    for part in (libraries, programs):
        for debug in (False, True):
            try:
                part(gate, debug)
            except RuntimeError as error:
                gate.failures.append(str(error))
    for failure in gate.failures:
        print('FAIL', failure)
    print(f'compiler-package-image: {gate.cases} checks, {len(gate.failures)} failures')
    return 1 if gate.failures else 0


if __name__ == '__main__':
    raise SystemExit(main())
