"""Check Exp of the RTL against a calculation in 45 digits, and the table of
rtl/x86_64/math.inc against the values it stands for."""

import argparse
from decimal import Decimal, getcontext
from fractions import Fraction
import math
import os
from pathlib import Path
import re
import struct
import subprocess
import sys

HERE = Path(__file__).resolve().parent
MATH_INC = HERE.parents[1] / 'rtl' / 'x86_64' / 'math.inc'
SMALLEST_NORMAL = 2.0 ** -1022
# the worst error allowed, in units of the last place
LIMIT = 0.55 if os.environ.get('PROCESSOR_ARCHITECTURE', 'AMD64') == 'AMD64' else 1.0
LIMIT_SUBNORMAL = 0.8

getcontext().prec = 45


def from_bits(text):
    return struct.unpack('<d', bytes.fromhex(text)[::-1])[0]


def to_bits(value):
    return struct.pack('>d', value).hex()


def check_table():
    """the bits in the source, calculated again"""
    source = MATH_INC.read_text(encoding='latin-1').lower()
    found = re.findall(r'\(tail:\$(\w{16});value:\$(\w{16})\)', source)
    step = Decimal(2).ln() / 128
    wrong = [] if len(found) == 128 else [f'{len(found)} rows']
    for index, row in enumerate(found):
        exact = (step * index).exp()
        value = float(exact)
        tail = float(Fraction(exact) / Fraction(value) - 1) if index else 0.0
        if row != (to_bits(tail), to_bits(value)):
            wrong.append(f'row {index}')
    constant = {name: from_bits(bits) for name, bits in re.findall(r'fpc_exp_(\w+): int64 = \$(\w{16});', source)}
    if constant.get('invstep') != float(1 / step):
        wrong.append('invstep')
    parts = Fraction(constant.get('step_hi', 0.0)) + Fraction(constant.get('step_lo', 0.0))
    if abs(parts - Fraction(step)) > Fraction(1, 2 ** 95):
        wrong.append('step')
    # an integer below 2^18 times the first part is exact in 53 bits
    if (Fraction(constant.get('step_hi', 1 / 3)) * 2 ** 43).denominator != 1:
        wrong.append('step_hi')
    return wrong


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--compiler', type=Path, required=True)
    parser.add_argument('--config', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    flags = 0x08000000 if os.name == 'nt' else 0
    failures = [f'table: {item}' for item in check_table()]
    cases = 0

    for level in ('-O1', '-O3'):
        work = output / level[1:]
        work.mkdir()
        compiled = subprocess.run([str(args.compiler.resolve()), '-n', '@' + str(args.config.resolve()), level,
                                   '-FU' + str(work), '-FE' + str(work), str(HERE / 'exp_cases.pas')],
                                  cwd=work, capture_output=True, timeout=120, creationflags=flags)
        (work / 'compile.log').write_bytes(compiled.stdout + compiled.stderr)
        if compiled.returncode != 0:
            failures.append(f'{level}: does not compile (see {work / "compile.log"})')
            continue
        exe = work / ('exp_cases.exe' if os.name == 'nt' else 'exp_cases')
        ran = subprocess.run([str(exe)], cwd=work, capture_output=True, timeout=120, creationflags=flags)
        lines = ran.stdout.decode(errors='replace').splitlines()
        (work / 'run.log').write_text('\n'.join(lines) + '\n', encoding='utf-8')
        failures += [f'{level}: {line}' for line in lines if line.startswith('FAIL')][:20]
        if ran.returncode != 0 or 'CHECKS OK' not in lines:
            failures.append(f'{level}: exit {ran.returncode}, no CHECKS OK')
        worst = {False: (0.0, None), True: (0.0, None)}
        for line in lines:
            if not re.fullmatch('[0-9A-F]{16} [0-9A-F]{16}', line):
                continue
            argument, result = map(from_bits, line.split())
            cases += 1
            exact = Decimal(argument).exp()
            rounded = float(exact)
            if math.isnan(result) or math.isinf(result):
                failures.append(f'{level}: Exp({argument!r}) = {result!r}')
                continue
            error = float(abs(Fraction(result) - Fraction(exact)) / Fraction(math.ulp(rounded)))
            subnormal = rounded < SMALLEST_NORMAL
            worst[subnormal] = max(worst[subnormal], (error, argument), key=lambda item: item[0])
        for subnormal, limit in ((False, LIMIT), (True, LIMIT_SUBNORMAL)):
            error, argument = worst[subnormal]
            print(f'{level} {"subnormal" if subnormal else "normal"} results: worst {error:.4f} ulp, Exp({argument!r})')
            if error > limit:
                failures.append(f'{level}: {error:.4f} ulp > {limit} at Exp({argument!r})')

    if cases == 0:
        failures.append('no cases')
    for failure in failures[:40]:
        print('FAIL ' + failure)
    print(f'RTL_EXP_GATE {"FAIL" if failures else "OK"} cases={cases} failures={len(failures)}')
    return 1 if failures else 0


if __name__ == '__main__':
    sys.exit(main())
