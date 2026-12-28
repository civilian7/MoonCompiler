"""x86_64-linux packages: build every case in dependency order, run the hosts,
check the lines they print and what the ELF files hold.

python3 -I run_gate.py --compiler <ppcx64> --config <moon-base.cfg> --product-config <fpc.cfg> --output <new folder>

"layers" (here) is three packages one on the other: with the product
configuration (debug and release) and without debug information. The other cases are
the load-time stages of qualification/dynamic-packages (their run.ps1 is the
Win64 runner), each also with debug information; the stages that load a
package while the program runs are not among them."""

import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess

HERE = Path(__file__).resolve().parent
STAGES = HERE.parent / 'dynamic-packages'

LAYERS = [
    'init trace base mid top',
    'TCat says meow dog=FALSE puppy=FALSE animal=TRUE greet=FALSE legs=4',
    'TDog says woof dog=TRUE puppy=FALSE animal=TRUE greet=TRUE legs=4',
    'TPuppy says yip woof dog=TRUE puppy=TRUE animal=TRUE greet=TRUE legs=4',
    'as hello puppy parent=TDog grandparent=TRUE',
    'as cat refused',
    'created 3',
    'interface hello host',
    'box 3 three',
    'ints 2 42',
    'names a+b TRUE',
    'strings 100000-99999-99998-9 47',
    'array 500500',
    'deep: EBase TPuppy failed in toppkg',
    'host catches EBase: TPuppy failed in toppkg',
    'host catches EMid: raised in midpkg',
    'EMid raised in midpkg',
    'host raise in package frames: other THostError from the host',
    'rtl raise: EConvertError',
    'thread 50 main 1',
    'thread raise: EBase TPuppy failed in toppkg',
    'resource hello hello',
    'translated annyeong annyeong',
    'host done',
    'final top',
    'final mid',
    'final base',
    'final trace',
]

# stage, packages (name, contained units) in dependency order, hosts (source, expected lines)
STAGE_CASES = [
    ('stage1', [('rtlpkg', []), ('TestPkg', ['PkgUnit'])],
     [('host.pas', ['hello from package', 'host ok'])]),
    ('stage2', [('rtlpkg', []), ('CommonPkg', ['BaseUnit']), ('SalesPkg', ['SalesUnit'])],
     [('host2.pas', ['sales(base:acme)', 'host2 ok']), ('host_fields.pas', ['host_fields ok'])]),
    ('stage3', [('rtlpkg', []), ('CommonPkg', ['InitUnit'])], [('host3.pas', [])]),
    ('stage6', [('rtlpkg', []), ('GenPkg', ['GenUnit'])], [('host16.pas', ['2 info 2 TItem 1', 'host16 ok'])]),
    ('stage7', [('rtlpkg', []), ('MopPkg', ['MopUnit'])], [('host17.pas', ['7 TRUE', 'host17 ok'])]),
    ('stage8', [('rtlpkg', []), ('SpecPkg', ['GenBase', 'SpecUnit']), ('UsePkg', ['UseUnit'])],
     [('host18.pas', ['2 1 TRUE', 'host18 ok'])]),
    ('stage10', [('rtlpkg', []), ('PoolPkg', ['PoolUnit']), ('ReadPkg', ['ReadUnit'])],
     [('host20.pas', ['40 1', 'host20 ok'])]),
    ('stage11', [('rtlpkg', []), ('AnswerPkg', ['AnswerUnit']), ('SendPkg', ['SendUnit'])],
     [('host21.pas', ['sent 7', 'host21 ok'])]),
    ('stage13', [('rtlpkg', []), ('ImplPkg', ['GenBox', 'ImplUnit']), ('UsePkg', ['UseUnit'])],
     [('host23.pas', ['4 3 2 2 5 0 3 TRUE', 'host23 ok'])]),
]


WINDOWS_IMPORT = b"stdcall; external 'kernel32.dll' name 'GetCurrentProcessId';"
LINUX_IMPORT = b"cdecl; external 'c' name 'getpid';"


class Gate:
    def __init__(self, compiler, output):
        self.compiler, self.output = compiler, output
        self.cases, self.failures = 0, []

    def check(self, name, ok, detail=''):
        self.cases += 1
        if ok:
            print(f'PASS {name}', flush=True)
        else:
            self.failures.append(name)
            print(f'FAIL {name}\n{str(detail)[-2500:]}', flush=True)
        return ok

    def folder(self, name, source):
        work = self.output / name
        shutil.copytree(source, work)
        # one source imports a routine of kernel32: the same test with libc's
        for unit in work.glob('*.pas'):
            text = unit.read_bytes()
            if WINDOWS_IMPORT in text:
                unit.write_bytes(text.replace(WINDOWS_IMPORT, LINUX_IMPORT))
        (work / 'out').mkdir()
        return work

    def compile(self, work, config, source, options=()):
        command = [str(self.compiler), '-n', '@' + str(config), '-vew', '-Fp' + str(work / 'out'), '-Fu.',
                   '-FUout', '-FEout', *options, source]
        done = subprocess.run(command, cwd=work, capture_output=True, timeout=600)
        log = (done.stdout + done.stderr).decode(errors='replace')
        (work / f'compile-{source}.log').write_text(' '.join(command) + '\n' + log, encoding='utf-8')
        return done.returncode, '\n'.join(
            line for line in log.splitlines() if re.search('Error|Fatal|ld|undefined', line))

    def build(self, case, work, config, source, options=()):
        code, log = self.compile(work, config, source, options)
        return self.check(f'{case} build {source}', code == 0, log)

    def run(self, case, work, program, expected, exact=False):
        # from another folder and without LD_LIBRARY_PATH: the libraries are found next to the program
        environment = {k: v for k, v in os.environ.items() if k != 'LD_LIBRARY_PATH'}
        ran = subprocess.run([str(work / 'out' / program)], cwd='/', env=environment, capture_output=True,
                             timeout=60)
        text = ran.stdout.decode(errors='replace')
        lines = [line.rstrip() for line in text.splitlines() if line.strip()]
        if exact:
            ok = lines == expected
        else:
            ok = all(wanted in text for wanted in expected)
        self.check(f'{case} run {program}', ran.returncode == 0 and ok,
                   f'exit {ran.returncode}\n{text}{ran.stderr.decode(errors="replace")}')

    def elf(self, case, work, names):
        """no copy of a package's object in a program, no relocation in read-only pages"""
        for name in names:
            path = work / 'out' / name
            relocations = subprocess.run(['readelf', '-rW', str(path)], capture_output=True, text=True).stdout
            dynamic = subprocess.run(['readelf', '-dW', str(path)], capture_output=True, text=True).stdout
            self.check(f'{case} {name} has no COPY relocation', 'R_X86_64_COPY' not in relocations)
            self.check(f'{case} {name} has no TEXTREL', 'TEXTREL' not in dynamic, dynamic)


# the units of a package are compiled first, and on x86_64-linux position
# independent (-Cg): they go into a shared library
def layers(gate, config, name, options):
    work = gate.folder(name, HERE / 'layers')
    for unit in ('Trace.pas', 'BaseUnit.pas', 'MidUnit.pas', 'TopUnit.pas'):
        if not gate.build(name, work, config, unit, ['-Cg', *options]):
            return
    packages = ['rtlpkg', 'basepkg', 'midpkg', 'toppkg']
    for package in packages:
        if not gate.build(name, work, config, package + '.dpk', options):
            return
    if not gate.build(name, work, config, 'host.dpr', [*options, *('-FP' + p for p in packages)]):
        return
    gate.run(name, work, 'host', LAYERS, exact=True)
    gate.elf(name, work, ['host', *(f'lib{p}.so' for p in packages)])


def stage(gate, config, source_folder, packages, hosts, options=()):
    name = source_folder + ('-gw' if options else '')
    work = gate.folder(name, STAGES / source_folder)
    for package, units in packages:
        for unit in units:
            if not gate.build(name, work, config, unit + '.pas', ['-Cg', *options]):
                return
        if not gate.build(name, work, config, package + '.dpk', options):
            return
    for source, expected in hosts:
        text = (work / source).read_text(encoding='utf-8-sig', errors='replace')
        used = ['-FPrtlpkg']
        for package, units in packages:
            if any(re.search(rf'(?m)^\s*{unit}\s*[,;]', text) for unit in units):
                used.append('-FP' + package)
        if gate.build(name, work, config, source, [*used, *options]):
            program = Path(source).stem
            gate.run(name, work, program, expected)
            gate.elf(name, work, [program])


def not_position_independent(gate, config):
    """a unit compiled without -Cg cannot go into a package: said by name;
    a program linked with packages compiles such a unit again"""
    name = 'no-pic'
    work = gate.folder(name, HERE / 'layers')
    for unit in ('Trace.pas', 'BaseUnit.pas'):
        if not gate.build(name, work, config, unit):
            return
    if not gate.build(name, work, config, 'rtlpkg.dpk'):
        return
    code, log = gate.compile(work, config, 'basepkg.dpk')
    text = (work / 'compile-basepkg.dpk.log').read_text(encoding='utf-8')
    gate.check(f'{name} package refuses the unit', code != 0 and 'without -Cg' in text, log)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--compiler', required=True, type=Path)
    parser.add_argument('--config', required=True, type=Path)
    parser.add_argument('--product-config', required=True, type=Path)
    parser.add_argument('--output', required=True, type=Path)
    parser.add_argument('--only', action='append', help='case name (repeatable)')
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True)
    gate = Gate(args.compiler.resolve(), output)
    product, base = args.product_config.resolve(), args.config.resolve()

    cases = {
        'layers': lambda: layers(gate, product, 'layers', []),
        'layers-release': lambda: layers(gate, product, 'layers-release', ['-dRELEASE']),
        # moon-base.cfg has no debug information, the product configuration above has it
        'layers-nodebug': lambda: layers(gate, base, 'layers-nodebug', ['-Mdelphi', '-Municodestrings',
                                         '-Manonymousfunctions', '-Mfunctionreferences']),
        'no-pic': lambda: not_position_independent(gate, product),
    }
    for case in STAGE_CASES:
        cases[case[0]] = lambda case=case: stage(gate, base, *case)
        cases[case[0] + '-gw'] = lambda case=case: stage(gate, base, *case, ['-gw3'])
    for name, case in cases.items():
        if not args.only or name in args.only:
            case()

    if gate.failures:
        print(f'linux-packages: {len(gate.failures)} of {gate.cases} checks failed: {", ".join(gate.failures)}')
        raise SystemExit(1)
    print(f'linux-packages: all {gate.cases} checks passed')


if __name__ == '__main__':
    main()
