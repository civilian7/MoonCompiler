"""Check "uses X in 'file'" and "contains X in 'file'": the file counts from the
folder of the source it is written in, whatever folder the compiler runs in,
also when the ppu of the unit using X is loaded; what was found from the
current folder or by name before still is.

python -I run_gate.py --compiler <ppcx64> --config <cfg> --output <new folder>"""

import argparse
import os
from pathlib import Path
import shutil
import subprocess
import time

FLAGS = 0x08000000 if os.name == 'nt' else 0
SUFFIX = '.exe' if os.name == 'nt' else ''


class Gate:
    def __init__(self, compiler, config, output):
        self.compiler, self.config, self.output = compiler, config, output
        self.cases, self.failures = 0, []

    def folder(self, name):
        work = self.output / name
        (work / 'out').mkdir(parents=True)
        return work

    def compile(self, work, source, cwd=None, options=(), out=None):
        out = out or work / 'out'
        command = [str(self.compiler), '-n', '@' + str(self.config), '-Munleashed', '-vew', *options,
                   f'-FU{out}', f'-FE{out}', str(source)]
        done = subprocess.run(command, cwd=cwd or work, capture_output=True, timeout=120, creationflags=FLAGS)
        return done.returncode, (done.stdout + done.stderr).decode(errors='replace')

    def says(self, work, name='Main', out=None):
        ran = subprocess.run([str((out or work / 'out') / (name + SUFFIX))], capture_output=True, timeout=60, creationflags=FLAGS)
        return ran.stdout.decode(errors='replace').split() if ran.returncode == 0 else [f'exit {ran.returncode}']

    def check(self, name, ok, detail=''):
        self.cases += 1
        if ok:
            print(f'PASS {name}')
        else:
            self.failures.append(f'{name}: {str(detail)[-900:]}')

    def built(self, name, work, source, expected, **options):
        code, log = self.compile(work, source, **options)
        got = self.says(work, out=options.get('out')) if code == 0 else log
        self.check(name, code == 0 and got == expected, got)


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding='utf-8')


def unit(path, answer, uses=''):
    name = path.stem
    write(path, f'unit {name};\ninterface\n{uses}\nfunction {name}Says: string;\nimplementation\n'
                f'function {name}Says: string;\nbegin\n  Result := {answer};\nend;\nend.\n')


def program(path, uses, *units):
    calls = ", ' ', ".join(f'{name}Says' for name in units)
    write(path, f'program {path.stem};\n{{$apptype console}}\n{uses}\nbegin\n  WriteLn({calls});\nend.\n')


def project(work):
    """src/Main names NamedU, that one DeepU below it and SideU beside src"""
    program(work / 'src' / 'Main.pas', "uses NamedU in 'named\\NamedU.pas';", 'NamedU')
    unit(work / 'src' / 'named' / 'NamedU.pas', "'named+' + DeepUSays + '+' + SideUSays",
         "uses DeepU in 'deep/DeepU.pas', SideU in '..\\..\\side\\SideU.pas';")
    unit(work / 'src' / 'named' / 'deep' / 'DeepU.pas', "'deep'")
    unit(work / 'side' / 'SideU.pas', "'side'")


changes = 0


def later(path, old, new):
    """a change the time of the file tells of (to two seconds)"""
    path.write_text(path.read_text(encoding='utf-8').replace(old, new), encoding='utf-8')
    global changes
    changes += 1
    stamp = time.time() + 10 * changes
    os.utime(path, (stamp, stamp))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--compiler', type=Path, required=True)
    parser.add_argument('--config', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    gate = Gate(args.compiler.resolve(), args.config.resolve(), output)
    everything = ['named+deep+side']

    # any current folder, the source given in full or relative
    for name, cwd, relative in (('outside', '.', True), ('source-folder', 'src', True), ('elsewhere', 'out', False)):
        work = gate.folder('from-' + name)
        project(work)
        source = work / 'src' / 'Main.pas'
        gate.built('from-' + name, work, os.path.relpath(source, work / cwd) if relative else source, everything, cwd=work / cwd)

    # the units are up to date: nothing is compiled again, and the files are
    # still known, so that a change of the deepest one is seen
    work = gate.folder('ppu')
    project(work)
    source = work / 'src' / 'Main.pas'
    gate.built('ppu-first', work, source, everything)
    ppus = {p.name: p.stat().st_mtime_ns for p in (work / 'out').glob('*.ppu')}
    gate.built('ppu-again', work, source, everything)
    again = {p.name: p.stat().st_mtime_ns for p in (work / 'out').glob('*.ppu')}
    gate.check('ppu-kept', ppus == again and len(ppus) >= 3, (ppus, again))
    later(work / 'src' / 'named' / 'deep' / 'DeepU.pas', "'deep'", "'deeper'")
    gate.built('ppu-source-changed', work, source, ['named+deeper+side'])
    gate.built('ppu-build-all', work, source, ['named+deeper+side'], options=['-B'])
    next((work / 'out').glob('[dD]eep[uU].ppu')).unlink()
    gate.built('ppu-missing', work, source, ['named+deeper+side'])

    # the whole folder moved, with its units: the ppu must not lead to the
    # sources of the old place, there or not
    moved = output / 'moved'
    shutil.copytree(work, moved)
    later(work / 'src' / 'named' / 'deep' / 'DeepU.pas', "'deeper'", "'oldplace'")
    gate.built('moved', moved, moved / 'src' / 'Main.pas', ['named+deeper+side'])
    later(moved / 'src' / 'named' / 'deep' / 'DeepU.pas', "'deeper'", "'newplace'")
    gate.built('moved-source-changed', moved, moved / 'src' / 'Main.pas', ['named+newplace+side'])

    # the file beside the source goes before one of the current folder, which
    # is still taken when it is the only one, as the unit path is
    work = gate.folder('order')
    program(work / 'src' / 'Main.pas', "uses OneU in 'sub\\OneU.pas';", 'OneU')
    unit(work / 'src' / 'sub' / 'OneU.pas', "'source'")
    unit(work / 'sub' / 'OneU.pas', "'current'")
    unit(work / 'path' / 'OneU.pas', "'path'")
    path = [f'-Fu{work / "path"}']
    for name, expected in (('source', 'source'), ('current', 'current'), ('path', 'path')):
        out = work / ('out-' + name)
        out.mkdir()
        gate.built('order-' + name, work, work / 'src' / 'Main.pas', [expected], options=path, out=out)
        if name != 'path':
            (work / ('src/sub' if name == 'source' else 'sub') / 'OneU.pas').unlink()

    # the name of a file alone, and a full name
    work = gate.folder('plain')
    program(work / 'src' / 'Main.pas', f"uses BesideU in 'BesideU.pas', FullU in '{work / 'full' / 'FullU.pas'}';", 'BesideU', 'FullU')
    unit(work / 'src' / 'BesideU.pas', "'beside'")
    unit(work / 'full' / 'FullU.pas', "'full'")
    gate.built('plain-and-full', work, work / 'src' / 'Main.pas', ['beside', 'full'])

    # the file with the extension written, beside others of the name; another
    # extension only where the written file is missing
    work = gate.folder('extension')
    for used, written in (('.pas', "'sub\\ExtU.pas'"), ('.pp', "'sub\\ExtU.pp'")):
        (work / used[1:]).mkdir()
        program(work / 'src' / 'Main.pas', f'uses ExtU in {written};', 'ExtU')
        unit(work / 'src' / 'sub' / 'ExtU.pas', "'pas'")
        unit(work / 'src' / 'sub' / 'ExtU.pp', "'pp'")
        gate.built('extension-' + used[1:], work, work / 'src' / 'Main.pas', [used[1:]], out=work / used[1:])
        (work / 'src' / 'sub' / ('ExtU' + used)).unlink()
        other = 'pp' if used == '.pas' else 'pas'
        (work / ('no-' + used[1:])).mkdir()
        gate.built('extension-no-' + used[1:], work, work / 'src' / 'Main.pas', [other], out=work / ('no-' + used[1:]))

    # a uses clause in an include file: from its folder, else from the
    # folder of the unit
    work = gate.folder('include')
    program(work / 'src' / 'Main.pas', "uses HostU in 'host\\HostU.pas';", 'HostU')
    unit(work / 'src' / 'host' / 'HostU.pas', "NearU.NearUSays + FarU.FarUSays", '{$I ..\\inc\\uses.inc}')
    write(work / 'src' / 'inc' / 'uses.inc', "uses NearU in 'near\\NearU.pas', FarU in 'far\\FarU.pas';\n")
    unit(work / 'src' / 'inc' / 'near' / 'NearU.pas', "'near'")
    unit(work / 'src' / 'host' / 'far' / 'FarU.pas', "'far'")
    gate.built('include', work, work / 'src' / 'Main.pas', ['nearfar'])
    later(work / 'src' / 'inc' / 'near' / 'NearU.pas', "'near'", "'nearer'")
    gate.built('include-source-changed', work, work / 'src' / 'Main.pas', ['nearerfar'])

    # a unit using another by its name that only the program gives a file
    work = gate.folder('by-name')
    program(work / 'src' / 'Main.pas', "uses AskU in 'a\\AskU.pas', AnswerU in 'b\\AnswerU.pas';", 'AskU')
    unit(work / 'src' / 'a' / 'AskU.pas', "'ask' + AnswerUSays", 'uses AnswerU;')
    unit(work / 'src' / 'b' / 'AnswerU.pas', "'answer'")
    gate.built('by-name', work, work / 'src' / 'Main.pas', ['askanswer'])

    # a package
    work = gate.folder('package')
    write(work / 'src' / 'Pack.pas', "package Pack;\n\ncontains\n  AskU in 'a\\AskU.pas',\n  Dotted.AnswerU in 'b\\Dotted.AnswerU.pas',\n"
                                     "  ByPathU;\n\nend.\n")
    unit(work / 'src' / 'a' / 'AskU.pas', "'ask' + ByPathUSays", 'uses Dotted.AnswerU, ByPathU;')
    write(work / 'src' / 'b' / 'Dotted.AnswerU.pas', 'unit Dotted.AnswerU;\ninterface\nimplementation\nend.\n')
    unit(work / 'path' / 'ByPathU.pas', "'path'")
    # a package takes its units compiled: by a program naming them so
    program(work / 'src' / 'Main.pas', "uses AskU in 'a\\AskU.pas', Dotted.AnswerU in 'b\\Dotted.AnswerU.pas', ByPathU;", 'AskU')
    path = [f'-Fu{work / "path"}']
    # an ELF library takes position independent units only; the package below
    # takes the ones this program compiles
    if os.name != 'nt':
        path.append('-Cg')
    gate.built('package-units', work, work / 'src' / 'Main.pas', ['askpath'], options=path)
    code, log = gate.compile(work, work / 'src' / 'Pack.pas', options=path)
    made = [p.name for p in (work / 'out').iterdir()]
    if 'Dynamic packages not supported' in log:
        print('SKIP package-contains: the target has no packages')
    else:
        gate.check('package-contains', code == 0 and any(n.lower().removeprefix('lib').startswith('pack') and n.lower().endswith(('.fpl', '.bpl', '.dll', '.so')) for n in made), (made, log))
    write(work / 'src' / 'Pack.pas', "package Pack;\ncontains GoneU in 'a\\GoneU.pas';\nend.\n")
    code, log = gate.compile(work, work / 'src' / 'Pack.pas')
    gate.check('package-missing', code != 0 and 'GoneU' in log and '(2,' in log, log)

    print(f'NAMED_UNITS_GATE {"OK" if not gate.failures else "FAIL"} cases={gate.cases} failures={len(gate.failures)}')
    for failure in gate.failures:
        print('FAIL', failure)
    raise SystemExit(1 if gate.failures else 0)


if __name__ == '__main__':
    main()
