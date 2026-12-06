"""Check {$LAZYRTTI ON}: the unit writes no RTTI for its non-class types, a
unit that needs one (TypeInfo, a record holding one) writes a private copy,
and two users of the same type link together."""

import argparse
import os
from pathlib import Path
import shutil
import subprocess

HERE = Path(__file__).resolve().parent
FLAGS = 0x08000000 if os.name == 'nt' else 0
EXPECTED = ['TLazyPoint TLazyHolder TLazyColor managed', 'TLazyColor']
ABSENT = [b'RTTI_$LAZYKINDS_$$_TLAZYUNUSED', b'RTTI_$LAZYKINDS_$$_TLAZYPOINT', b'RTTI_$LAZYKINDS_$$_PLAZYPOINT',
          b'RTTI_$LAZYKINDS_$$_TLAZYCOLOR']


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--compiler', type=Path, required=True)
    parser.add_argument('--config', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    work = args.output
    shutil.rmtree(work, ignore_errors=True)
    work.mkdir(parents=True)
    for source in HERE.glob('*.pas'):
        shutil.copy(source, work)
    failures = []
    command = [str(args.compiler), '-n', '@' + str(args.config), '-Munleashed', '-FU' + str(work), '-FE' + str(work),
               '-Fu' + str(work), str(work / 'lazy_main.pas')]
    compiled = subprocess.run(command, cwd=work, capture_output=True, timeout=120, creationflags=FLAGS)
    if compiled.returncode != 0:
        failures.append(('compile', (compiled.stdout + compiled.stderr).decode(errors='replace')[-2000:]))
    else:
        ran = subprocess.run([str(work / 'lazy_main.exe')], cwd=work, capture_output=True, timeout=60,
                             creationflags=FLAGS)
        lines = ran.stdout.decode(errors='replace').strip().splitlines()
        print('PASS run' if lines == EXPECTED else 'FAIL run')
        if lines != EXPECTED:
            failures.append(('run', lines))
        unit_object = (work / 'LazyKinds.o').read_bytes()
        present = [name.decode() for name in ABSENT if name in unit_object]
        print('PASS no-persistent-rtti' if not present else 'FAIL no-persistent-rtti')
        if present:
            failures.append(('no-persistent-rtti', present))
    print('LAZY_RTTI_GATE %s cases=2 failures=%d' % ('OK' if not failures else 'FAIL', len(failures)))
    if failures:
        raise AssertionError(failures)


if __name__ == '__main__':
    main()
