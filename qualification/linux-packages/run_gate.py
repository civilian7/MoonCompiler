"""x86_64-linux packages: build every case in dependency order, run the hosts,
check the lines they print and what the ELF files hold.

python3 -I run_gate.py --compiler <ppcx64> --config <moon-base.cfg> --product-config <fpc.cfg> --output <new folder>

On Windows, with a toolchain that has the Linux target (scripts/linux-target), --distribution <name> builds everything
here and runs it in that WSL distribution.

"layers" (here) is three packages one on the other: with the product
configuration (debug and release) and without debug information. "runtime" (here)
loads packages while the program runs: order, reloading, threadvars of threads
made before and after, exceptions, a failing initialization, the program's end
with threads still in the packages. "delayed" (here) is functions imported
"delayed", in one program and declared by a unit of a package; "asm" (here) the
Win64 unwind directives of assembler routines; "reraise" (here) "raise" of a
handler inside the scope of an "autofree" variable. The stage cases are those of
qualification/dynamic-packages (their run.ps1 is the Win64 runner), each also
with debug information. Their sources are the same but for what names Windows:
"X.fpl" is "libX.so" here, and shim/Windows.pas stands for the Windows unit."""

import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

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

DELAYED = [
    'loaded before: FALSE', 'sum 204.285', 'sum 204.285', 'loaded after: TRUE', 'ms 55.25 35.50', 'count 1 2 3 4',
    'varargs 15 7 1.25 text 2.5']
for title in ('library', 'unit library', 'symbol', 'number'):
    DELAYED += [f'{title}: TRUE TRUE'] * 2 + [f'{title} after: 2']
DELAYED += ['ms caller 307', 'threads 0', 'delayed ok']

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
    # the stages that load packages while the program runs
    ('stage3rt', [('rtlpkg', []), ('CommonPkg', ['SharedIntf']), ('SalesPkg', ['SalesUnit']),
                  ('LazyPkg', ['LazyUnit']), ('PlainPkg', ['PlainUnit'])],
     [('host5.pas', ['GetClass loaded  : TRUE', 'Describe         : sales-plugin', 'GetClass unloaded: FALSE']),
      ('host6.pas', ['host6 ok']), ('host7.pas', ['getclass: TRUE', 'final   : done', 'host7 ok']),
      ('host10.pas', ['host10 ok']), ('host11.pas', ['GetClass unloaded: FALSE', 'host11 ok']),
      ('host12.pas', ['host12 ok'])]),
    ('stage4', [('rtlpkg', []), ('BasePkg', ['BaseRegUnit']), ('RegPkg', ['RegUnit', 'RegUnit2']),
                ('Reg2Pkg', ['Reg2Unit']), ('RunPkg', ['PlainUnit']), ('DirOk', []), ('DirRun', [])],
     [('host13.pas', ['host13 ok']), ('host14.pas', ['host14 ok']),
      ('Probe.pas', ['PACKAGEFLAGS = 1'], ['libDirOk.so']), ('Probe.pas', ['PACKAGEFLAGS = 0'], ['libDirRun.so']),
      ('Probe.pas', ['PACKAGEFLAGS = 2'], ['libRunPkg.so'])]),
    ('stage5', [('rtlpkg', []), ('BaseVerPkg', ['BaseVerUnit']), ('PlugVerPkg', ['PlugVerUnit'])],
     [('host15.pas', ['plugin(base)', 'host15 ok'])]),
    ('stage9', [('rtlpkg', []), ('FormPkg', ['FormUnit', 'FormReg'])], [('host19.pas', ['host19 ok'])]),
    ('stage12', [('rtlpkg', []), ('LatePkg', ['LateQuiet', 'LateUnit'])],
     [('host22.pas', ['late 1 2 kept TRUE TRUE', 'quiet 1 2 1 2', 'thread 00 56 main 1 2', 'early thread 1 2',
                      'exit procedure', 'late gone kept', 'unloaded'] * 2 + ['host22 ok'])]),
]

ROUND = [
    'late init: late -one latewide latehidden', 'late: late late -one latewide latehidden',
    'late: +late +late +one latewide latehidden', 'late: -late -late +one latewide latehidden', 'reset: one',
    'late: late late -one latewide latehidden', 'late end: late latewide',
    'late init: late -one latewide latehidden', 'late: late late -one latewide latehidden',
    'late end: late latewide', 'unloaded +one +one changed']
SAME = [
    'start: onetwowide',
    'default: one one two wide hidden two', 'default user: one w1 user w2', 'default host: host one user hostwide',
    'set: +one +one +two wide hidden +two', 'set user: +one w1 +user w2', 'set host: +host +one +user hostwide',
    'unit: -one -one -two wide hidden -two', 'unit user: -one w1 +user w2', 'unit host: +host -one +user hostwide']
# One difference from Windows: a WideString typed constant is a literal in the
# image here (Windows makes it anew from a table), and finalizing its unit
# clears it: finalized and initialized again in the same image (the last three
# lines before the unload) it is empty
AGAIN = [line.replace(' latewide latehidden', '').replace(' latewide', '') for line in ROUND[7:10]]
ROUND = ROUND[:7] + AGAIN + ROUND[10:]
# a host whose expected lines are all it prints
EXACT = {
    'host24.pas': SAME + ROUND + ROUND + ['late init: late -one latewide latehidden',
                                          'late: +late +late +one latewide latehidden', 'host24 ok'],
    'plain24.pas': SAME + ['plain24 ok'],
}
STAGE_CASES.append(('stage14', [('rtlpkg', []), ('TextPkg', ['TextUnit', 'QuietUnit']), ('UserPkg', ['UserUnit']),
                                ('LatePkg', ['LateQuiet', 'LateUnit'])],
                    [('host24.pas', []), ('plain24.pas', [])]))
# packages a host is linked with that its uses clause does not show at a line's start
EXTRA_PACKAGES = {'host15.pas': ['-FPBaseVerPkg']}
# hosts linked with the RTL package only, whatever their uses clause names
# (run.ps1: linking BasePkg would pin it)
ONLY_RTL = {'host13.pas', 'host14.pas', 'Probe.pas'}
LINKED_FORM = '''program linked;

{$mode delphi}

uses
  Windows, SysUtils, Classes, FormUnit;

var
  Module: HMODULE;
begin
  GetModuleHandleExW(6, Pointer(TOrderForm), Module);
  { its text is the package's resource, not the program's }
  WriteLn(FindResource(Module, 'TORDERFORM', PChar(RT_RCDATA)) <> 0, ' ',
    LockResource(LoadResource(Module, FindResource(Module, 'TORDERFORM', 'FORMFILE'))) <> nil, ' ',
    FindResource(HInstance, 'TORDERFORM', PChar(RT_RCDATA)) <> 0);
end.
'''
# options a package of a stage is built with
PACKAGE_OPTIONS = {('stage9', 'FormPkg'): ['-FaFormReg']}


WINDOWS_IMPORT = b"stdcall; external 'kernel32.dll' name 'GetCurrentProcessId';"
LINUX_IMPORT = b"cdecl; external 'c' name 'getpid';"


class Gate:
    def __init__(self, compiler, output, distribution=None):
        self.compiler, self.output, self.distribution = compiler, output, distribution
        self.cases, self.failures = 0, []

    def linux(self, command, **more):
        """runs a program in / on Linux, its paths given as this system has them"""
        if self.distribution:
            command = ['wsl', '-d', self.distribution, '--cd', '/', '-e'] + [
                f'/mnt/{part.drive[0].lower()}{part.as_posix()[2:]}' if isinstance(part, Path) else part for part in command]
        return subprocess.run([str(part) for part in command], cwd=None if self.distribution else '/',
                              capture_output=True, **more)

    def readelf(self, option, path):
        done = self.linux(['readelf', option, path], check=True)
        return done.stdout.decode(errors='replace')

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
        for unit in work.glob('*.pas'):
            text = unit.read_bytes()
            # one source imports a routine of kernel32: the same test with libc's
            changed = text.replace(WINDOWS_IMPORT, LINUX_IMPORT)
            # a package is libX.so here
            # (with $LIBPREFIX the prefix stands instead of "lib")
            changed = changed.replace(b"'xPlugVerPkg42.fpl'", b"'xPlugVerPkg42.so'")
            changed = re.sub(rb"'(\w+)\.fpl'", rb"'lib\1.so'", changed)
            # one declares a routine of kernel32 itself: the shim has it
            changed = re.sub(rb"function GetModuleHandleExW\([^)]*\): LongBool; stdcall;\s*"
                             rb"external 'kernel32.dll';", b'', changed)
            if changed != text:
                unit.write_bytes(changed)
        shutil.copy(HERE / 'shim' / 'Windows.pas', work)
        (work / 'out').mkdir()
        return work

    def compile(self, work, config, source, options=()):
        target = []
        if self.distribution:
            target = ['-Tlinux']
            if config.name != 'fpc.cfg':  # which has these itself
                target += ['-dPOSIX', '-XPx86_64-linux-', f'-XR{self.compiler.parents[2] / "sysroot" / "x86_64-linux"}']
        command = [str(self.compiler), '-n', *target, '@' + str(config), '-vew', '-Fp' + str(work / 'out'), '-Fu.',
                   '-FUout', '-FEout', *options, source]
        done = subprocess.run(command, cwd=work, capture_output=True, timeout=600)
        log = (done.stdout + done.stderr).decode(errors='replace')
        (work / f'compile-{source}.log').write_text(' '.join(command) + '\n' + log, encoding='utf-8')
        return done.returncode, '\n'.join(
            line for line in log.splitlines() if re.search('Error|Fatal|ld|undefined', line))

    def build(self, case, work, config, source, options=()):
        code, log = self.compile(work, config, source, options)
        return self.check(f'{case} build {source}', code == 0, log)

    def run(self, case, work, program, expected, exact=False, arguments=()):
        # from another folder and without LD_LIBRARY_PATH: the libraries are found next to the program
        environment = {k: v for k, v in os.environ.items() if k != 'LD_LIBRARY_PATH'}
        try:
            ran = self.linux([work / 'out' / program, *arguments], env=environment, timeout=60)
        except subprocess.TimeoutExpired as expired:
            return self.check(f'{case} run {program}', False, f'no end within 60 s\n{expired.stdout}')
        text = ran.stdout.decode(errors='replace')
        lines = [line.rstrip() for line in text.splitlines() if line.strip()]
        if exact:
            ok = lines == expected
        else:
            ok = all(wanted in text for wanted in expected)
        self.check(' '.join([f'{case} run {program}', *arguments]), ran.returncode == 0 and ok,
                   f'exit {ran.returncode}\n{text}{ran.stderr.decode(errors="replace")}')

    def elf(self, case, work, names):
        """no copy of a package's object in a program, no relocation in read-only pages"""
        for name in names:
            path = work / 'out' / name
            relocations, dynamic = self.readelf('-rW', path), self.readelf('-dW', path)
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
        extra = PACKAGE_OPTIONS.get((source_folder, package), [])
        if not gate.build(name, work, config, package + '.dpk', [*options, *extra]):
            return
    built = set()
    for source, expected, *arguments in hosts:
        arguments = arguments[0] if arguments else []
        program = Path(source).stem
        exact = source in EXACT
        if source not in built:
            text = (work / source).read_text(encoding='utf-8-sig', errors='replace')
            used = [] if program.startswith('plain') else ['-FPrtlpkg', *EXTRA_PACKAGES.get(source, [])]
            for package, units in packages:
                if package != 'rtlpkg' and used and source not in ONLY_RTL and any(
                        re.search(rf'(?m)^\s*{unit}\s*[,;]', text) for unit in units):
                    used.append('-FP' + package)
            if not gate.build(name, work, config, source, [*used, *options]):
                continue
            built.add(source)
            gate.elf(name, work, [program])
        gate.run(name, work, program, EXACT[source] if exact else expected, exact, arguments)
    if source_folder == 'stage9':
        # the same form in a package the program is linked with
        (work / 'linked.pas').write_text(LINKED_FORM, encoding='utf-8')
        if gate.build(name, work, config, 'linked.pas', ['-FPrtlpkg', '-FPFormPkg', *options]):
            gate.run(name, work, 'linked', ['TRUE TRUE FALSE'], True)
    if source_folder == 'stage4':
        rejected(gate, config, name, work, 'DirBad.dpk', '13030')
        rejected(gate, config, name, work, 'Host1.pas', '13031', ['-FPDirOk'])


def rejected(gate, config, case, work, source, message, options=()):
    code, log = gate.compile(work, config, source, ['-vq', *options])
    text = (work / f'compile-{source}.log').read_text(encoding='utf-8')
    gate.check(f'{case} {source} rejected with {message}', code != 0 and f'({message})' in text, log)


def runtime(gate, config, name, options):
    work = gate.folder(name, HERE / 'runtime')
    for unit in ('Api.pas', 'LowUnit.pas', 'MidUnit.pas', 'TopUnit.pas', 'BadFirst.pas', 'BadSecond.pas'):
        if not gate.build(name, work, config, unit, ['-Cg', *options]):
            return
    for package in ('rtlpkg', 'apipkg', 'lowpkg', 'midpkg', 'toppkg', 'badpkg'):
        if not gate.build(name, work, config, package + '.dpk', options):
            return
    if not gate.build(name, work, config, 'host.dpr', [*options, '-FPrtlpkg', '-FPapipkg']):
        return
    gate.run(name, work, 'host', ['host done'])
    gate.elf(name, work, ['host'])
    if gate.build(name, work, config, 'static.dpr', options):
        gate.run(name, work, 'static',
                 ['Could not load package libapipkg.so: the program is not linked with the RTL package'], True)


def delayed(gate, config, name, options):
    work = gate.folder(name, HERE / 'delayed')
    if not gate.build(name, work, config, 'sales.dpr', ['-Cg', *options]):
        return

    def needed(image):
        found = re.findall(r'NEEDED.*\[(.*)\]', gate.readelf('-dW', work / 'out' / image))
        gate.check(f'{name} {image} needs no delayed library',
                   not any(re.search('sales|nosuch|unusedlib|icuuc', library) for library in found), found)

    # one image: the program finds libsales.so by the run path it is given
    if gate.build(name, work, config, 'host.dpr', [*options, '-k-rpath=$ORIGIN', '-ohost1']):
        gate.run(name, work, 'host1', DELAYED, exact=True)
        needed('host1')
    # without SysUtils, which the product's memory manager uses
    if gate.build(name, work, config, 'bare.dpr', [*options, '-dMOONCOMPILER_VANILLA_RUNTIME']):
        ran = gate.linux([work / 'out' / 'bare'], timeout=60)
        out, error = ran.stdout.decode(errors='replace'), ran.stderr.decode(errors='replace')
        gate.check(f'{name} run bare', ran.returncode == 212 and out.startswith('before') and
                   'nosuch' in error and 'NoFunction' in error, f'{ran.returncode}\n{out}{error}')
    # the declarations and some of the calls in a package
    if not gate.build(name, work, config, 'DelayUnit.pas', ['-Cg', '-B', *options]):
        return
    for package in ('rtlpkg', 'delaypkg'):
        if not gate.build(name, work, config, package + '.dpk', options):
            return
    if gate.build(name, work, config, 'host.dpr', [*options, '-FPrtlpkg', '-FPdelaypkg', '-ohost2']):
        gate.run(name, work, 'host2', DELAYED, exact=True)
        gate.elf(name, work, ['host2', 'libdelaypkg.so'])
        needed('host2')
        needed('libdelaypkg.so')


def asm_directives(gate, config, name, options):
    work = gate.folder(name, HERE / 'asm')
    if gate.build(name, work, config, 'asmdirectives.dpr', options):
        gate.run(name, work, 'asmdirectives', ['5 9 42', '25777 393'], exact=True)
    if gate.build(name, work, config, 'keepxmm.dpr', options):
        gate.run(name, work, 'keepxmm', ['5'], exact=True)
    code, log = gate.compile(work, config, 'handlerdirective.dpr', options)
    gate.check(f'{name} .seh_handler is refused', code != 0 and 'handlerdirective.dpr(10' in log, log)


RERAISE = [
    '0 TFirst:first gone',
    '1 free-a* TFirst:first gone',
    '2 free-b* free-a* TFirst:first gone',
    '3 free-a* gone TSecond:second',
    '4 free-a* TFirst:first gone',
    'default free-a* TFirst:first gone',
    'around 0 in:first gone outer free-c* TSecond:outer',
    'around 1 free-a* in:first gone outer free-c* TSecond:outer',
    'around 2 free-b* free-a* in:first gone outer free-c* TSecond:outer',
    'around 3 free-a* gone in:second outer free-c* TSecond:outer',
    'around 4 free-a* in:first gone outer free-c* TSecond:outer',
    'stack empty TRUE',
]


def reraise(gate, config, name, options):
    work = gate.folder(name, HERE / 'reraise')
    if gate.build(name, work, config, 'reraise.dpr', options):
        gate.run(name, work, 'reraise', RERAISE, exact=True)


def realconst(gate, config, name, options):
    work = gate.folder(name, HERE / 'realconst')
    if gate.build(name, work, config, 'realconst.dpr', options):
        gate.run(name, work, 'realconst', ['failures=0'], exact=True)


WHOLE = [
    'strings \u00c4\u00df\ud55c\uae00\u00d1 6 3.142|      42|x',
    'floats TRUE 7FEFFFFFFFFFFFFF 0000000000000001 2.35 0.479425538604203 1.414213562373095',
    'exception deep 21',
    'fault EAccessViolation',
    'thread 500500 from the thread 21',
    'generics 9605 TList<System.LongInt>',
    'rtti Blue \uc774\ub984',
    'end',
]


def whole(gate, config, name, options):
    work = gate.folder(name, HERE / 'program')
    if gate.build(name, work, config, 'whole.dpr', options):
        gate.run(name, work, 'whole', WHOLE, exact=True)
        gate.elf(name, work, ['whole'])


def folders(gate, config, name, options):
    """the units' folder is not the package's, where an object of the unit's name lies: the unit's own is linked, once"""
    work = gate.folder(name, HERE / 'folders')
    (work / 'units').mkdir()
    if not (gate.build(name, work, config, 'rtlpkg.dpk', options) and
            gate.build(name, work, config, 'BaseU.pas', ['-Cg', '-dOLD', *options])):
        return
    (work / 'out' / 'BaseU.ppu').unlink()
    apart = [*options, '-FUunits', '-Fuunits']
    if gate.build(name, work, config, 'BaseU.pas', ['-Cg', *apart]) and gate.build(name, work, config, 'Pack.dpk', apart):
        code = (work / 'out' / 'libPack.so').read_bytes()
        gate.check(f'{name} links the unit of the units\' folder',
                   (123456789).to_bytes(4, 'little') in code and (987654321).to_bytes(4, 'little') not in code)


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
    sys.stdout.reconfigure(encoding='utf-8')
    parser = argparse.ArgumentParser()
    parser.add_argument('--compiler', required=True, type=Path)
    parser.add_argument('--config', required=True, type=Path)
    parser.add_argument('--product-config', required=True, type=Path)
    parser.add_argument('--output', required=True, type=Path)
    parser.add_argument('--distribution', help='on Windows: the WSL distribution that runs what is built')
    parser.add_argument('--only', action='append', help='case name (repeatable)')
    args = parser.parse_args()
    if (sys.platform == 'win32') != bool(args.distribution):
        parser.error('--distribution is for Windows, and needed there')
    output = args.output.resolve()
    output.mkdir(parents=True)
    gate = Gate(args.compiler.resolve(), output, args.distribution)
    product, base = args.product_config.resolve(), args.config.resolve()

    cases = {
        'layers': lambda: layers(gate, product, 'layers', []),
        'layers-release': lambda: layers(gate, product, 'layers-release', ['-dRELEASE']),
        # moon-base.cfg has no debug information, the product configuration above has it
        'layers-nodebug': lambda: layers(gate, base, 'layers-nodebug', ['-Mdelphi', '-Municodestrings',
                                         '-Manonymousfunctions', '-Mfunctionreferences']),
        'no-pic': lambda: not_position_independent(gate, product),
        'runtime': lambda: runtime(gate, product, 'runtime', []),
        'runtime-release': lambda: runtime(gate, product, 'runtime-release', ['-dRELEASE']),
        'runtime-nodebug': lambda: runtime(gate, base, 'runtime-nodebug', ['-Mdelphi', '-Municodestrings',
                                           '-Manonymousfunctions', '-Mfunctionreferences']),
    }
    for case, configuration, options in (
            ('', product, []), ('-release', product, ['-dRELEASE']),
            ('-nodebug', base, ['-Mdelphi', '-Municodestrings', '-Manonymousfunctions', '-Mfunctionreferences'])):
        cases['delayed' + case] = lambda case=case, configuration=configuration, options=options: delayed(
            gate, configuration, 'delayed' + case, options)
        cases['asm' + case] = lambda case=case, configuration=configuration, options=options: asm_directives(
            gate, configuration, 'asm' + case, options)
        cases['reraise' + case] = lambda case=case, configuration=configuration, options=options: reraise(
            gate, configuration, 'reraise' + case, options)
        cases['realconst' + case] = lambda case=case, configuration=configuration, options=options: realconst(
            gate, configuration, 'realconst' + case, options)
        cases['whole' + case] = lambda case=case, configuration=configuration, options=options: whole(
            gate, configuration, 'whole' + case, options)
        cases['folders' + case] = lambda case=case, configuration=configuration, options=options: folders(
            gate, configuration, 'folders' + case, options)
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
