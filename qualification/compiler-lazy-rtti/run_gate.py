"""Check {$LAZYRTTI ON}: the unit writes no RTTI for its non-class types, a
unit that needs one (TypeInfo, a record holding one) writes a private copy,
and two users of the same type link together. LazyNested: a private copy
written in the middle of the table of the field that needs it first."""

import argparse
import os
from pathlib import Path
import shutil
import subprocess

HERE = Path(__file__).resolve().parent
FLAGS = 0x08000000 if os.name == 'nt' else 0
SUFFIX = '.exe' if os.name == 'nt' else ''
EXPECTED = ['TLazyPoint TLazyHolder TLazyColor managed', 'TLazyColor']
NESTED = [
    'THolder: First@16 TNestFormat Two@56 Byte Three@57 Byte Four@58 Byte Five@59 Byte _MonitorData@8 Pointer',
    'TSecond: Head@16 LongInt Inner@24 TNestInner Format@40 TNestFormat _MonitorData@8 Pointer',
    'TNestFormat: Format@0 Word Device@8 Pointer Aspect@16 LongWord Index@20 LongInt Inner@24 TNestInner',
    'TNestInner: Low@0 Int64 High@8 Int64',
]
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
        ran = subprocess.run([str(work / ('lazy_main' + SUFFIX))], cwd=work, capture_output=True, timeout=60,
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
    command[-1] = str(work / 'LazyNested.pas')
    compiled = subprocess.run(command, cwd=work, capture_output=True, timeout=120, creationflags=FLAGS)
    if compiled.returncode != 0:
        lines = (compiled.stdout + compiled.stderr).decode(errors='replace')[-2000:]
    else:
        ran = subprocess.run([str(work / ('LazyNested' + SUFFIX))], cwd=work, capture_output=True, timeout=60,
                             creationflags=FLAGS)
        lines = ran.stdout.decode(errors='replace').strip().splitlines()
    print('PASS nested' if lines == NESTED else 'FAIL nested')
    if lines != NESTED:
        failures.append(('nested', lines))
    print('LAZY_RTTI_GATE %s cases=3 failures=%d' % ('OK' if not failures else 'FAIL', len(failures)))
    if failures:
        raise AssertionError(failures)


if __name__ == '__main__':
    main()
