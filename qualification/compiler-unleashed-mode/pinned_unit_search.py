"""A pinned unit's ppu is taken from the unit search path when its .pin says it was made from the pinned source,
and compiled again (into the program's unit folder) when the source changed.

  python pinned_unit_search.py --compiler <ppcx64.exe> --config <moon-base.cfg> --output <dir>
"""
import argparse
import shutil
import subprocess
import sys
from pathlib import Path

PROGRAM = 'program pinprog;\nbegin\n  WriteLn(\'ok\');\nend.\n'
MM = 'mormot.core.fpcx64mm'


def pinned_source(config):
    """the memory manager's source the configuration pins"""
    for line in Path(config).read_text(encoding='utf-8', errors='replace').splitlines():
        if line.strip().startswith('--pinned-unit=' + MM + '='):
            text = line.strip().split('=', 2)[2]
            return Path(text.replace('$FPCBINDIR', str(Path(config).parent)))
    sys.exit('no pinned ' + MM + ' in ' + config)


def compile_program(args, src, unit_out, extra):
    command = [args.compiler, '@' + args.config, '-FU' + str(unit_out), '-FE' + str(unit_out), '-vq'] + extra + \
        [str(src / 'pinprog.pas')]
    result = subprocess.run(command, capture_output=True, text=True)
    if result.returncode != 0:
        sys.exit('compile failed:\n' + result.stdout + result.stderr)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--compiler', required=True)
    parser.add_argument('--config', required=True)
    parser.add_argument('--output', required=True)
    args = parser.parse_args()

    root = Path(args.output)
    shutil.rmtree(root, ignore_errors=True)
    src, lib, out1, out2 = (root / n for n in ('src', 'lib', 'out1', 'out2'))
    for folder in (src, lib, out1, out2):
        folder.mkdir(parents=True)
    (src / 'pinprog.pas').write_text(PROGRAM)

    # the library's: made once, with its .pin
    compile_program(args, src, lib, [])
    assert (lib / (MM + '.pin')).exists(), 'no .pin beside the library ppu'

    # a program: takes the library's ppu, compiles none of its own
    compile_program(args, src, out1, ['-Fu' + str(lib)])
    assert not (out1 / (MM + '.ppu')).exists(), 'the pinned unit was compiled again beside the program'
    assert subprocess.run([str(out1 / 'pinprog.exe')], capture_output=True, text=True).stdout.strip() == 'ok'

    # another pinned source (a copy with one more line): the library's ppu is not its - compiled beside the program
    changed = src / (MM + '.pas')
    changed.write_bytes(pinned_source(args.config).read_bytes() + b'\n{ changed }\n')
    compile_program(args, src, out2, ['-Fu' + str(lib), '--pinned-unit=' + MM + '=' + str(changed)])
    assert (out2 / (MM + '.ppu')).exists(), 'a ppu made from another source was taken'

    print('pinned-unit-search: OK')


if __name__ == '__main__':
    main()
