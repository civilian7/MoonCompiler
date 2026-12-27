#!/usr/bin/env python3
"""End a program while its other threads run; load and unload a library a hundred times.

Threads of a program still run while the program finalizes, up to ExitProcess: whatever the end gives back before
that is taken from under them. Each mode is repeated, the first access violation of any thread fails the run. The
census builds must count the heap of such a program without reading it as corrupt. An unloaded library must still
give everything back."""
from __future__ import annotations
import argparse
from collections import Counter
import os
from pathlib import Path
import subprocess

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
WINDOWS = os.name == 'nt'
SUFFIX = '.exe' if WINDOWS else ''
MODES = ('none', 'plain', 'start', 'starts', 'allocate') + (('library',) if WINDOWS else ())


def build(arguments: list[str], directory: Path, source: str) -> Path:
    directory.mkdir(parents=True, exist_ok=True)
    done = subprocess.run(arguments + ['-B', f'-FU{directory}', f'-FE{directory}', str(HERE / source)],
                          cwd=directory, capture_output=True, text=True, errors='replace')
    if done.returncode:
        raise SystemExit(f'{source} did not compile in {directory}:\n{done.stdout[-2000:]}{done.stderr[-500:]}')
    return directory / (Path(source).stem + SUFFIX)


def repeat(program: Path, mode: str, count: int, failures: list[str], check=None) -> None:
    results: Counter = Counter()
    for _ in range(count):
        try:
            done = subprocess.run([str(program), mode], cwd=program.parent, capture_output=True, text=True,
                                  errors='replace', timeout=30)
        except subprocess.TimeoutExpired:
            results['does not end'] += 1
            continue
        problem = check(done.stdout) if check and done.returncode == 7 else ''
        if done.returncode != 7:
            problem = f'exit code {done.returncode & 0xFFFFFFFF:#x} {done.stdout.strip()[-60:]}'
        results[problem] += 1
    good = results.pop('', 0)
    print(f'{program.parent.name} {mode}: {good}/{count}', flush=True)
    for problem, times in results.most_common(5):
        failures.append(f'{program.parent.name} {mode}: {times} of {count}: {problem}')


def report_done(output: str) -> str:
    return '' if 'FPCMM_REPORTMEMORYLEAKS_DONE' in output else 'the leak report did not finish'


def report_clean(output: str) -> str:
    return report_done(output) or ('a leak where there is none' if 'leak' in output.replace('LEAKS', '') else '')


def report_leaks(output: str) -> str:
    wanted = ('small block leak x3 of', 'medium block leak of', 'large block leak of')
    return report_done(output) or ', '.join('not reported: ' + kind for kind in wanted if output.count(kind) != 1)


def diagnostic_leaks(output: str) -> str:
    return diagnostic_sound(output) or ('' if 'live-blocks=5 ' in output else 'not the five blocks left behind')


def diagnostic_sound(output: str) -> str:
    if 'first-violation' in output:
        return 'a sound heap reads as corrupt'
    return '' if 'live-blocks=' in output else 'no census'


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    binary = ROOT / 'toolchain/bin'
    parser.add_argument('--compiler', type=Path,
                        default=binary / ('x86_64-win64/ppcx64.exe' if WINDOWS else 'fpc'))
    parser.add_argument('--config', type=Path, default=(binary / 'x86_64-win64/moon-base.cfg' if WINDOWS
                                                        else ROOT / 'toolchain/etc/moon-base.cfg'))
    parser.add_argument('--output', type=Path, default=ROOT / '.qualification/process-end-gate')
    parser.add_argument('--count', type=int, default=100)
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    base = [str(args.compiler.resolve()), '-n', '@' + str(args.config.resolve())]
    failures: list[str] = []

    for option in ('O-', 'O3'):
        directory = output / option
        program = build(base + ['-' + option], directory, 'process_end.dpr')
        if WINDOWS:
            build(base + ['-' + option], directory, 'process_end_library.dpr')
        for mode in MODES:
            repeat(program, mode, args.count, failures)

    program = build(base + ['-O2', '-dFPCMM_REPORTMEMORYLEAKS'], output / 'report', 'process_end.dpr')
    repeat(program, 'none', 5, failures, report_clean)
    repeat(program, 'leak', 5, failures, report_leaks)
    for mode in ('starts', 'allocate'):
        repeat(program, mode, args.count // 2, failures, report_done)
    program = build(base + ['-O2', '-dFPCX64MM_DIAGNOSTIC'], output / 'diagnostic', 'process_end.dpr')
    repeat(program, 'leak', 5, failures, diagnostic_leaks)
    for mode in ('none', 'starts', 'allocate'):
        repeat(program, mode, args.count // 2, failures, diagnostic_sound)

    if WINDOWS:
        host = build(base + ['-O2'], output / 'O3', 'library_host.dpr')
        done = subprocess.run([str(host)], cwd=host.parent, capture_output=True, text=True, timeout=120)
        print('library loaded and unloaded 100 times: exit code', done.returncode, 'growth KB, MB', done.stdout.strip())
        grown = [int(word) for word in done.stdout.split()] if done.returncode == 0 else []
        if len(grown) != 2 or grown[0] > 1024 or grown[1] > 64:
            failures.append(f'the unloaded library kept memory: {done.returncode} {done.stdout.strip()}')

    for failure in failures:
        print('FAIL', failure)
    if failures:
        raise SystemExit(1)
    print('PROCESS_END_GATE_PASS')


if __name__ == '__main__':
    main()
