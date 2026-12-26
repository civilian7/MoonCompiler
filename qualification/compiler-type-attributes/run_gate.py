"""Check the attributes of types: a forward declaration and the declaration that
completes it may both have some, the type has all of them (the completing one's
first, as Delphi 13 - EXPECTED is its output), and a specialization has those of
its generic type. The types are also read from the PPU."""

import argparse
import os
from pathlib import Path
import shutil
import subprocess

HERE = Path(__file__).resolve().parent
FLAGS = 0x08000000 if os.name == 'nt' else 0
EXPECTED = [
    'TFwd: fwd',
    'TBoth: b-real b-fwd',
    'TSame: same same',
    'TMany: m4 m5 m1 m2 m3',
    'IFwd: i-fwd',
    'IBoth: ib-real ib-fwd',
    'TPlain: p-real',
    'TNest: n-fwd',
    'TNestB: nb-real nb-fwd',
    'TX: x',
    'TUse:',
    'TGen<Integer>: g-fwd',
    'TGenB<Integer>: gb-real gb-fwd',
    'self: gself',
    'selfbyte: gself',
    'sfw: gsf-real gsf-fwd',
    'sfi: gsf-real gsf-fwd',
    'sgw: gsg-fwd',
    'sgi: gsg-fwd',
    'rec: grec 300Truez',
    'reci: grec 300Truez',
    'int: gint',
    'arr: garr',
    'TGenP<Integer>: gp',
    'TLocal: impl',
]
INCOMPLETE = ['Forward type not resolved "TNever"', 'Forward type not resolved "INever"']


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--compiler', type=Path, required=True)
    parser.add_argument('--config', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    work = args.output.resolve()
    shutil.rmtree(work, ignore_errors=True)
    units = work / 'units'
    failures = []

    def compile_in(folder, name, *options):
        folder.mkdir(parents=True, exist_ok=True)
        shutil.copy(HERE / name, folder)
        command = [str(args.compiler.resolve()), '-n', '@' + str(args.config.resolve()), '-Munleashed',
                   '-Mprefixedattributes', *options, '-FU' + str(folder), '-FE' + str(folder),
                   str(folder / name)]
        done = subprocess.run(command, cwd=folder, capture_output=True, timeout=120, creationflags=FLAGS)
        return done.returncode, (done.stdout + done.stderr).decode(errors='replace')

    def check(name, passed, detail):
        print(('PASS ' if passed else 'FAIL ') + name)
        if not passed:
            failures.append((name, detail))

    def run_case(name, folder, *options):
        code, log = compile_in(folder, 'type_attrs.pas', *options)
        lines = log[-2000:]
        if code == 0:
            ran = subprocess.run([str(folder / 'type_attrs.exe')], cwd=folder, capture_output=True, timeout=60,
                                 creationflags=FLAGS)
            lines = ran.stdout.decode(errors='replace').strip().splitlines()
        check(name, lines == EXPECTED, lines)

    units.mkdir(parents=True)
    shutil.copy(HERE / 'TypeAttrs.pas', units)
    run_case('one-compile', units, '-Fu' + str(units))
    # the unit from its PPU: without its source
    (units / 'TypeAttrs.pas').unlink()
    run_case('from-ppu', work / 'user', '-Fu' + str(units))
    code, log = compile_in(work / 'incomplete', 'type_attrs_incomplete.pas')
    check('incomplete', code != 0 and all(text in log for text in INCOMPLETE) and 'nternal error' not in log, log[-2000:])

    print('TYPE_ATTRIBUTES_GATE %s cases=3 failures=%d' % ('OK' if not failures else 'FAIL', len(failures)))
    if failures:
        raise AssertionError(failures)


if __name__ == '__main__':
    main()
