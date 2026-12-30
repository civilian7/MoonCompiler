"""Check what the compiler says when a unit of a package, or one named with
-Fa, would have to be compiled first: which unit and why, at the place that
names it, and never an internal error. Following it makes the package build.

python -I run_gate.py --compiler <ppcx64> --config <cfg> --output <new folder>"""

import argparse
import os
from pathlib import Path
import subprocess
import time


class Gate:
    def __init__(self, compiler, config, output):
        self.compiler, self.config, self.output = compiler, config, output
        self.cases, self.failures, self.clock = 0, [], int(time.time()) - 100000

    def write(self, work, name, text):
        # the time a PPU keeps of its source counts in steps of two seconds
        self.clock += 10
        (work / name).write_text(text, encoding='utf-8')
        os.utime(work / name, (self.clock, self.clock))

    def compile(self, work, source, *options):
        done = subprocess.run([str(self.compiler), '-n', '@' + str(self.config), '-Mdelphi', '-vewq', '-Fu.', '-Fp.',
                               '-FE.', '-FU.', *options, source], cwd=work, capture_output=True, timeout=180)
        return done.returncode, (done.stdout + done.stderr).decode(errors='replace')

    def ok(self, work, source, *options):
        code, log = self.compile(work, source, *options)
        if code != 0:
            raise RuntimeError(f'{work.name}/{source}: {log[-900:]}')

    def check(self, name, ok, detail=''):
        self.cases += 1
        if ok:
            print(f'PASS {name}')
        else:
            self.failures.append(f'{name}: {str(detail)[-900:]}')

    def says(self, name, work, source, expected, *options):
        code, log = self.compile(work, source, *options)
        self.check(name, code != 0 and expected in log and 'nternal error' not in log and 'finishmodule' not in log, log)

    def package(self, name):
        """Pack contains TopU (line 5), which uses BaseU"""
        work = self.output / name
        work.mkdir(parents=True)
        self.write(work, 'rtlpkg.dpk', 'package rtlpkg;\ncontains\n  system;\nend.\n')
        self.write(work, 'BaseU.pas', base(1))
        self.write(work, 'TopU.pas', 'unit TopU;\ninterface\nuses BaseU;\nfunction Top: Integer;\nimplementation\n'
                                     'function Top: Integer;\nbegin\n  Result := Base;\nend;\nend.\n')
        self.write(work, 'Pack.dpk', 'package Pack;\nrequires\n  rtlpkg;\ncontains\n  TopU;\nend.\n')
        self.ok(work, 'rtlpkg.dpk', '-WB110000000')
        return work


def base(number, extra=''):
    return (f'unit BaseU;\ninterface\n{extra}\nfunction Base: Integer;\nimplementation\n'
            f'function Base: Integer;\nbegin\n  Result := {number};\nend;\nend.\n')


def missing(gate):
    work = gate.package('missing')
    gate.says('a contained unit without a PPU', work, 'Pack.dpk',
              'Pack.dpk(5,7) Fatal: (10077) Unit TopU has to be compiled before Pack: no PPU')
    gate.ok(work, 'TopU.pas')
    gate.ok(work, 'Pack.dpk')
    gate.check('compiled first, the package builds', (work / 'Pack.fpl').is_file())


def source_changed(gate):
    work = gate.package('source')
    gate.ok(work, 'TopU.pas')
    gate.write(work, 'BaseU.pas', base(2))
    gate.says('the source of a unit below was changed', work, 'Pack.dpk',
              '(10078) Unit BaseU has to be compiled again before Pack: ')
    gate.says('and the file is named', work, 'Pack.dpk', 'BaseU.pas is not the source its PPU was made from')
    gate.ok(work, 'TopU.pas')
    gate.ok(work, 'Pack.dpk')
    gate.check('compiled again, the package builds', (work / 'Pack.fpl').is_file())


def unit_changed(gate):
    work = gate.package('unit')
    gate.ok(work, 'TopU.pas')
    gate.write(work, 'BaseU.pas', base(2, 'type TMore = record A, B: Integer; end;'))
    gate.ok(work, 'BaseU.pas')
    gate.says('a unit below was compiled again', work, 'Pack.dpk',
              '(10079) Unit TopU has to be compiled again before Pack: its PPU was made with another version of unit BaseU')
    gate.ok(work, 'TopU.pas')
    gate.ok(work, 'Pack.dpk')
    gate.check('compiled again with it, the package builds', (work / 'Pack.fpl').is_file())


def build_all(gate):
    work = gate.package('all')
    gate.ok(work, 'TopU.pas')
    gate.says('-B with a package', work, 'Pack.dpk', 'has to be compiled again before Pack: all units are to be built (-B)', '-B')


def no_source(gate):
    work = gate.package('nosource')
    (work / 'TopU.pas').unlink()
    gate.says('neither PPU nor source', work, 'Pack.dpk', "(10022) Can't find unit TopU used by Pack")


def named(gate):
    work = gate.package('named')
    gate.write(work, 'Main.pas', 'program Main;\nbegin\nend.\n')
    gate.says('-Fa with a unit without a PPU', work, 'Main.pas',
              '(10077) Unit BaseU has to be compiled before Main: no PPU', '-FaBaseU')
    gate.ok(work, 'BaseU.pas')
    gate.ok(work, 'Main.pas', '-FaBaseU')
    gate.check('compiled first, the program builds', True)


def folders(gate):
    """the units' folder is not the package's, where an object of the unit's name lies: the unit's own is linked, once"""
    work = gate.package('folders')
    for folder in ('units', 'out'):
        (work / folder).mkdir()
    gate.write(work, 'BaseU.pas', base(987654321))
    gate.ok(work, 'BaseU.pas', '-FUout')
    (work / 'out' / 'BaseU.ppu').unlink()
    gate.write(work, 'BaseU.pas', base(123456789))
    apart = ['-FUunits', '-Fuunits', '-FEout']
    gate.ok(work, 'TopU.pas', *apart)
    gate.ok(work, 'Pack.dpk', *apart)
    code = (work / 'out' / 'Pack.fpl').read_bytes()
    gate.check("the unit of the units' folder is linked",
               (123456789).to_bytes(4, 'little') in code and (987654321).to_bytes(4, 'little') not in code)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--compiler', type=Path, required=True)
    parser.add_argument('--config', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    if args.output.exists():
        parser.error(f'output already exists: {args.output}')
    gate = Gate(args.compiler.resolve(), args.config.resolve(), args.output.resolve())
    for part in (missing, source_changed, unit_changed, build_all, no_source, named, folders):
        try:
            part(gate)
        except RuntimeError as error:
            gate.failures.append(str(error))
    for failure in gate.failures:
        print('FAIL', failure)
    print(f'compiler-package-rebuild: {gate.cases} checks, {len(gate.failures)} failures')
    return 1 if gate.failures else 0


if __name__ == '__main__':
    raise SystemExit(main())
