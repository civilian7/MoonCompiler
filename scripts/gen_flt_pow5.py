#!/usr/bin/env python3
"""Makes rtl/inc/flt_pow5.inc: the powers of five with which System reads and writes a Double, in 128 bits
(Lemire, Number Parsing at a Gigabyte per Second, 2021, appendix B; to 342 instead of 308 for the writing).

    python scripts/gen_flt_pow5.py [--check]"""

from pathlib import Path
import sys

TARGET = Path(__file__).resolve().parents[1] / "rtl" / "inc" / "flt_pow5.inc"
LOWEST, HIGHEST = -342, 342


def power(exponent: int) -> int:
    if exponent >= 0:
        value = 5 ** exponent
        size = value.bit_length()
        return value << 128 - size if size <= 128 else value >> size - 128
    divisor = 5 ** -exponent
    size = divisor.bit_length()
    # -27 to -1: rounded up, so that a decimal that is a Double exactly is found to be one; below, cut off
    return (1 << size + 127) // divisor + (1 if exponent >= -27 else 0)


def text() -> str:
    lines = ["{ The powers of five of flt_exact.inc: 5^power * 2^n, n such that the highest of the 128 bits is set.",
             "  0 to 55 are exact, -27 to -1 rounded up, the others cut off.",
             "  Made by scripts/gen_flt_pow5.py - do not edit. }",
             "const",
             f"    C_POW5_MIN = {LOWEST};",
             f"    C_POW5_MAX = {HIGHEST};",
             "    flt_pow5: array [ C_POW5_MIN .. C_POW5_MAX ] of TFltPow5 = ("]
    for exponent in range(LOWEST, HIGHEST + 1):
        value = power(exponent)
        assert value >> 127 == 1
        lines.append(f"        ( h: qword(${value >> 64:016X}); l: qword(${value & (1 << 64) - 1:016X}) )"
                     + ("," if exponent < HIGHEST else ""))
    return "\r\n".join(lines + ["    );", ""])


if "--check" in sys.argv:
    if TARGET.read_bytes().replace(b"\r\n", b"\n") != text().replace("\r\n", "\n").encode("ascii"):
        sys.exit(f"{TARGET.name} is not what {Path(__file__).name} makes")
    print("FLT_POW5 OK")
else:
    TARGET.write_bytes(text().encode("ascii"))
