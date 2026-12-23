"""A pinned unit's ppu is taken from the unit search path when its .pin says it was made from the pinned source,
and compiled again (into the program's unit folder) when the source changed. The folder the source is in does not
matter, and a configuration file can name its own folder ($THISCFGDIR): a toolchain and a library made with it can
be installed somewhere else.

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


def compile_program(args, src, unit_out, extra, config=None):
    command = [args.compiler, '@' + str(config or args.config), '-FU' + str(unit_out), '-FE' + str(unit_out), '-vq'] + extra + \
        [str(src / 'pinprog.pas')]
    result = subprocess.run(command, capture_output=True, text=True, encoding='utf-8', errors='replace')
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
    src, lib, out1, out2, out3 = (root / n for n in ('src', 'lib', 'out1', 'out2', 'out3'))
    for folder in (src, lib, out1, out2, out3):
        folder.mkdir(parents=True)
    (src / 'pinprog.pas').write_text(PROGRAM)

    # the library's: made once, with its .pin
    compile_program(args, src, lib, [])
    assert (lib / (MM + '.pin')).exists(), 'no .pin beside the library ppu'

    # a program: takes the library's ppu, compiles none of its own
    compile_program(args, src, out1, ['-Fu' + str(lib)])
    assert not (out1 / (MM + '.ppu')).exists(), 'the pinned unit was compiled again beside the program'
    assert subprocess.run([str(out1 / 'pinprog.exe')], capture_output=True, text=True, encoding='utf-8', errors='replace').stdout.strip() == 'ok'

    # the same source (its time kept, as an installer does) in another folder, and the library found by a configuration beside it, all moved to a folder with
    # a space and letters outside ASCII: still the library's ppu
    moved = root / 'moved \ube5b'
    shutil.copytree(lib, moved / 'lib')
    shutil.rmtree(lib)
    (moved / 'mm').mkdir()
    shutil.copy2(pinned_source(args.config), moved / 'mm' / (MM + '.pas'))
    base = [line for line in Path(args.config).read_text(encoding='utf-8').splitlines()
            if not line.strip().startswith('--pinned-unit=')]
    (moved / 'paths.cfg').write_text('\n'.join(base) + '\n-Fu$THISCFGDIR/lib\n--pinned-unit=' + MM +
                                     '=$THISCFGDIR/mm/' + MM + '.pas\n')
    (moved / 'all.cfg').write_text('#INCLUDE $THISCFGDIR/paths.cfg\n')
    compile_program(args, src, out3, ['-n'], moved / 'all.cfg')
    assert not (out3 / (MM + '.ppu')).exists(), 'the pinned unit was compiled again after a move'

    # another pinned source (a copy with one more line): the library's ppu is not its - compiled beside the program
    changed = src / (MM + '.pas')
    changed.write_bytes(pinned_source(args.config).read_bytes() + b'\n{ changed }\n')
    compile_program(args, src, out2, ['-Fu' + str(moved / 'lib'), '--pinned-unit=' + MM + '=' + str(changed)])
    assert (out2 / (MM + '.ppu')).exists(), 'a ppu made from another source was taken'

    print('pinned-unit-search: OK')


if __name__ == '__main__':
    main()
