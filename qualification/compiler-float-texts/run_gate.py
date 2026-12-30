#!/usr/bin/env python3
"""A Double or a Single written in source, read by Val or written by Str is correctly rounded.

The reference is exact arithmetic (fractions, decimal). See README.md for the rules of Str.

    run_gate.py --compiler PPCX64 --config MOON_BASE_CFG --output DIR [--count N] [--seed N]
"""

from __future__ import annotations

import argparse
from collections import Counter
import decimal
from decimal import Decimal, ROUND_FLOOR, ROUND_HALF_EVEN
from fractions import Fraction
import math
import os
from pathlib import Path
import random
import shutil
import struct
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
FLAGS = 0x08000000 if os.name == "nt" else 0
SINGLE_INFINITY = 0x7F800000
decimal.setcontext(decimal.Context(prec=1300, Emin=-999999, Emax=999999))


def double_of(bits: int) -> float:
    return struct.unpack("<d", struct.pack("<Q", bits))[0]


def bits_of(value: float) -> int:
    return struct.unpack("<Q", struct.pack("<d", value))[0]


def single_of(bits: int) -> float:
    return struct.unpack("<f", struct.pack("<I", bits))[0]


def exact_double(bits: int) -> Fraction:
    return Fraction(2) ** 1024 if bits == 0x7FF << 52 else Fraction(double_of(bits))


def exact_single(bits: int) -> Fraction:
    return Fraction(2) ** 128 if bits == SINGLE_INFINITY else Fraction(single_of(bits))


def nearest(text: str, exact, infinity: int, sign: int) -> int:
    """the bits of the number nearest to the exact value of the text, a half to the even one"""
    sign = sign if text.startswith("-") else 0
    value = abs(Fraction(text))
    low, high = 0, infinity
    if value >= exact(infinity):
        return sign | infinity
    while high - low > 1:
        middle = (low + high) // 2
        if exact(middle) <= value:
            low = middle
        else:
            high = middle
    half = (exact(low) + exact(high)) / 2
    return sign | (low if value < half or (value == half and low % 2 == 0) else high)


def nearest_double(text: str) -> int:
    return nearest(text, exact_double, 0x7FF << 52, 1 << 63)


def nearest_single(text: str) -> int:
    return nearest(text, exact_single, SINGLE_INFINITY, 1 << 31)


# ---- what Str must write

def rounded(value: Decimal, digits: int) -> Decimal:
    """to so many digits, a half to the even digit"""
    return value.quantize(Decimal(1).scaleb(value.adjusted() - digits + 1), ROUND_HALF_EVEN)


def at_place(value: Decimal, place: int, kept: int, single: bool) -> int:
    """value / 10^place, a half away from zero; kept: the digits that are left"""
    scaled = value.scaleb(-place)
    whole = int(scaled.to_integral_value(ROUND_FLOOR))
    half = whole + Decimal("0.5")
    if scaled >= half:
        return whole + 1
    # the number as it was written
    if not single and kept <= 14 and Decimal(repr(float(value))).scaleb(-place) == half:
        return whole + 1
    if single and kept <= 6:
        ten = rounded(value, 10)
        if half - ten.scaleb(-place) <= Decimal(20).scaleb(ten.adjusted() - 9 - place):
            return whole + 1
    return whole


def written(value: float, width: int, places: int, single: bool) -> str:
    digits, exponent_digits = (10, 2) if single else (17, 3)
    sign = "-" if math.copysign(1, value) < 0 else ""
    if not math.isfinite(value):
        text = "Nan" if math.isnan(value) else (sign or "+") + "Inf"
        return text.rjust(digits + exponent_digits + 4 if width < 0 else width)
    exact = abs(Decimal(value))
    if exact:
        most = rounded(exact, digits)
        before = most.adjusted() + 1
    if places >= 0:
        whole = 0
        if exact and before + places >= digits:
            whole = int(most.scaleb(places))
        elif exact and before + places >= 0:
            whole = at_place(exact, -places, before + places, single)
        text = str(whole).rjust(places + 1, "0")
        if places:
            text = text[:-places] + "." + text[-places:]
        if len(sign + text) <= 255:
            return (sign + text).rjust(max(width, 0))
    count = digits if width < 0 else min(max(width - 4 - exponent_digits, 2), digits)
    text, exponent = "0" * count, 0
    if exact:
        exponent = before - 1
        whole = int(most.scaleb(digits - before)) if count == digits else \
            at_place(exact, before - count, count, single)
        text = str(whole)
        if len(text) > count:
            text = text[:-1]
            exponent += 1
    return (f"{sign or ' '}{text[0]}.{text[1:]}E{'-' if exponent < 0 else '+'}"
            f"{abs(exponent):0{exponent_digits}}").rjust(width)


# ---- the numbers

def random_digits(rng: random.Random, count: int) -> str:
    return str(rng.randint(10 ** (count - 1), 10 ** count - 1))


def half_text(low: Fraction, high: Fraction) -> tuple[str, int]:
    middle = (low + high) / 2
    twos = middle.denominator.bit_length() - 1
    return str(middle.numerator * 5 ** twos), -twos


def around_half(low: Fraction, high: Fraction, rng: random.Random):
    whole, power = half_text(low, high)
    zeros = rng.randint(1, 25)
    yield f"{whole}E{power}"
    yield f"{int(whole) * 10 ** zeros + 1}E{power - zeros}"
    yield f"{int(whole) * 10 ** zeros - 1}E{power - zeros}"
    if len(whole) > 24:
        cut = rng.randint(17, 24)
        yield f"{whole[:cut]}E{power + len(whole) - cut}"


KNOWN = ["0.000000927570850", "-31469811328.31917", "5.81114E-310", "9007199254740993.0000000001", "1E23", "8.5E22",
         "1.7976931348623157E308", "2.2250738585072011E-308", "4.9406564584124654E-324", "2.4703282292062328E-324",
         "2.4703282292062327E-324", "3.4028235E38", "1.4E-45", "7.1E-46", "7.0E-46", "0.1", "1.0", "123456789012345678"]
# of these, the bits are written down too: the three texts that showed the defect
KNOWN_BITS = {"0.000000927570850": 0x3EAF1FC5DECD6E77, "-31469811328.31917": 0xC21D4EFCDA0146D5,
              "5.81114E-310": 0x6AF941C804C9}


def number_texts(count: int, rng: random.Random):
    yield from KNOWN
    for index in range(count):
        size = 1 + index % 17
        text = random_digits(rng, size)
        yield f"{text[0]}.{text[1:] or '0'}"
        yield f"-{text}E{rng.randint(-20, 5)}"
        yield f"{random_digits(rng, 1 + index % 19)}E{rng.randint(-340, 308 - 19)}"
        yield f"{random_digits(rng, rng.randint(20, 200))}E{rng.randint(-400, 60)}"
        yield repr(double_of(rng.getrandbits(rng.randint(1, 52)) | 1)).replace("e", "E")
        bits = rng.randint(bits_of(1e-5), bits_of(1e17)) if index % 2 else rng.randint(1, 0x7FEFFFFFFFFFFFFE)
        yield from around_half(exact_double(bits), exact_double(bits + 1), rng)
        bits = rng.randint(1, SINGLE_INFINITY - 1) if index % 2 else rng.randint(0x3A000000, 0x4D000000)
        yield from around_half(exact_single(bits), exact_single(bits + 1), rng)


# what Val answers to a text that is no number, or an odd one: Double, Single, error position. Not a matter of
# rounding, and as it always was
ODD_TEXTS = [
    (".", 0, 0, 0), ("E5", 0, 0, 0), (".E5", 0, 0, 0), ("1E", 0, 0, 3), ("1E+", 0x3FF << 52, 0x3F800000, 0),
    ("", 0, 0, 1), ("  ", 0, 0, 3), ("-", 0, 0, 2), ("  -5", 0xC014 << 48, 0xC0A00000, 0), ("- 5", 0, 0, 2),
    ("5 ", 0, 0, 2), ("1.2.3", 0, 0, 4), ("1,5", 0, 0, 2), ("$10", 0, 0, 1), ("0x10", 0, 0, 2), ("1e+-5", 0, 0, 4),
    ("Inf", 0x7FF << 52, SINGLE_INFINITY, 0), ("-inf", 0xFFF << 52, 0xFF800000, 0), ("+INF", 0x7FF << 52, SINGLE_INFINITY, 0),
    ("nan", 0xFFF8 << 48, 0xFFC00000, 0), ("Infinity", 0, 0, 1), ("1e400", 0x7FF << 52, SINGLE_INFINITY, 0),
    ("-1e-400", 1 << 63, 1 << 31, 0), ("0E99999999", 0, 0, 0), ("-0", 1 << 63, 1 << 31, 0),
    ("1E99999999999", 0x7FF << 52, SINGLE_INFINITY, 0), ("1E-99999999999", 0, 0, 0), ("1.e5", 0x40F86A << 40, 0x47C35000, 0)]

# written by hand: Double or Single, width, places, the text
SHOWN = [
    ("D", 1.005, 0, 2, "1.01"), ("D", 2.675, 0, 2, "2.68"), ("D", 1.0049999999999997, 0, 2, "1.00"),
    ("D", 0.5, 0, 0, "1"), ("D", 2.5, 0, 0, "3"), ("D", 0.49999999999999994, 0, 0, "0"), ("D", 0.125, 0, 2, "0.13"),
    ("D", 9.995, 0, 2, "10.00"), ("D", -0.001, 0, 2, "-0.00"), ("D", 0.1, -1, -1, " 1.0000000000000001E-001"),
    ("D", 1e23, 0, 0, "99999999999999992000000"), ("D", 2.0 ** -25, -1, -1, " 2.9802322387695312E-008"),
    ("D", 5e-324, -1, -1, " 4.9406564584124654E-324"), ("D", 1.7976931348623157e308, 0, 2, " 1.8E+308"),
    ("D", 0.0, -1, -1, " 0.0000000000000000E+000"), ("D", 0.1, 0, 20, "0.10000000000000001000"),
    ("F", single_of(0x3DCCCCCD), 15, -1, " 1.00000001E-01"), ("F", single_of(0x3DCCCCCD), -1, -1, " 1.000000015E-01"),
    ("F", single_of(0x3F80A3D7), 0, 2, "1.01"), ("F", 16777216.0, 0, 0, "16777216")]


def questions(count: int, rng: random.Random):
    """(what, question, answer)"""
    for text in number_texts(count, rng):
        if len(text) <= 250:
            yield "Val Double", f"V {text}", f"{nearest_double(text):016X} 0"
            yield "Val Single", f"S {text}", f"{nearest_single(text):08X} 0"
    for text, double, single, code in ODD_TEXTS:
        yield "Val, odd texts", f"V {text}", f"{double:016X} {code}"
        yield "Val, odd texts", f"S {text}", f"{single:08X} {code}"

    def show(kind: str, value: float, width: int, places: int, answer: str = ""):
        single = kind == "F"
        number = struct.unpack("<I", struct.pack("<f", value))[0] if single else bits_of(value)
        digits = "" if places >= 0 else \
            f", {(10 if single else 17) if width < 0 else min(max(width - (6 if single else 7), 2), 10 if single else 17)} digits"
        return (f"Str {'Single' if single else 'Double'}{digits or ', places'}", f"{kind} ${number:X} {width} {places}",
                answer or written(value, width, places, single))

    for item in SHOWN:
        assert written(item[1], item[2], item[3], item[0] == "F") == item[4], item
        yield show(*item)
    for index in range(count):
        value = double_of(rng.getrandbits(64))
        amount = rng.randint(-10 ** 12, 10 ** 12) / 10 ** rng.randint(0, 6)
        places = rng.randint(1, 8)
        half = float(f"{random_digits(rng, 1 + index % 13)}5E-{places}")
        for number in (value, amount, half, rng.randint(1, 2 ** 53) / 2.0 ** rng.randint(0, 60)):
            for width in (-1, 23, 22, rng.randint(0, 30)):
                yield show("D", number, width, -1)
            for shown_places in (0, 2, places - 1, rng.randint(3, 25)):
                yield show("D", number, rng.randint(0, 20), shown_places)
        single = single_of(rng.randint(0, SINGLE_INFINITY) | rng.getrandbits(1) << 31)
        for number in (single, struct.unpack("<f", struct.pack("<f", amount))[0]):
            for width in (-1, 15, 14, rng.randint(0, 20)):
                yield show("F", number, width, -1)
            for shown_places in (0, 2, rng.randint(1, 12)):
                yield show("F", number, 0, shown_places)


# ---- the constants of a source

def constants_program(texts: list[str]) -> str:
    """each text as a typed constant, in an expression, as a named constant and as an argument"""
    lines = ["program float_constants;", "{$mode delphi}{$excessprecision off}", "var", "  Failures: Integer;",
             "procedure Check(const Way, Text: ShortString; Found, Expected: Int64);", "begin",
             "  if Found <> Expected then", "  begin", "    Inc(Failures);",
             "    WriteLn(Way, ' ', HexStr(Found, 16), ' ', HexStr(Expected, 16), ' ', Text);", "  end;", "end;",
             "procedure CheckDouble(const Way, Text: ShortString; const V: Double; Expected: Int64);",
             "begin Check(Way, Text, PInt64(@V)^, Expected); end;",
             "procedure CheckSingle(const Way, Text: ShortString; const V: Single; Expected: Int64);",
             "begin Check(Way, Text, PCardinal(@V)^, Expected); end;"]
    names = []
    for start in range(0, len(texts), 50):
        name = f"Part{start // 50}"
        names.append(name)
        part = texts[start:start + 50]
        lines += [f"procedure {name};", "const"]
        body = []
        for index, text in enumerate(part):
            single_fits = abs(Fraction(text)) < exact_single(SINGLE_INFINITY - 1)
            double = f"Int64(${nearest_double(text):016X})"
            single = f"${nearest_single(text):08X}"
            shown = f"'{text}'"
            lines += [f"  N{index} = {text};", f"  D{index}: Double = {text};"]
            body += [f"  CheckDouble('Double typed', {shown}, D{index}, {double});",
                     f"  V := {text}; CheckDouble('Double assigned', {shown}, V, {double});",
                     f"  CheckDouble('Double named', {shown}, N{index}, {double});",
                     f"  CheckDouble('Double argument', {shown}, {text}, {double});"]
            if single_fits:
                lines.append(f"  S{index}: Single = {text};")
                body += [f"  CheckSingle('Single typed', {shown}, S{index}, {single});",
                         f"  S := {text}; CheckSingle('Single assigned', {shown}, S, {single});",
                         f"  CheckSingle('Single argument', {shown}, {text}, {single});"]
        lines += ["var", "  V: Double;", "  S: Single;", "begin", *body, "end;"]
    return "\n".join([*lines, "begin", *(f"  {name};" for name in names), "  WriteLn('failures=', Failures);", "end.", ""])


def execute(command: list[str], work: Path) -> str:
    done = subprocess.run(command, cwd=work, capture_output=True, timeout=600, creationflags=FLAGS)
    output = (done.stdout + done.stderr).decode("utf-8", "replace")
    if done.returncode != 0:
        raise SystemExit(f"FAIL {Path(command[0]).name}: exit code {done.returncode}\n{output[-3000:]}")
    return output


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", type=Path, required=True)
    parser.add_argument("--config", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--count", type=int, default=600)
    parser.add_argument("--seed", type=int, default=20261230)
    args = parser.parse_args()
    if os.name != "nt":
        # there System calculates with the 80-bit Extended, and flt_exact.inc is not used
        print("FLOAT_TEXTS_GATE SKIPPED: only where ValReal is a Double")
        return 0
    work = args.output.resolve()
    shutil.rmtree(work, ignore_errors=True)
    work.mkdir(parents=True)
    execute([sys.executable, str(ROOT / "scripts" / "gen_flt_pow5.py"), "--check"], work)
    for text, bits in KNOWN_BITS.items():
        assert nearest_double(text) == bits, text

    rng = random.Random(args.seed)
    asked = list(questions(args.count, rng))
    (work / "questions.txt").write_bytes("".join(f"{question}\r\n" for _, question, _ in asked).encode("ascii"))
    # a constant ends at 255 characters; the spelling of a source needs a digit first
    constants = [text for text in number_texts(args.count // 6, rng) if len(text) < 200]
    (work / "float_constants.pas").write_text(constants_program(constants), encoding="ascii")
    shutil.copy(HERE / "float_texts.pas", work)

    failures = 0
    for mode in ("O-", "O3"):
        units = work / mode
        units.mkdir()
        for name in ("float_texts", "float_constants"):
            execute([str(args.compiler), "-n", f"@{args.config}", f"-{mode}", f"-FU{units}", f"-FE{units}",
                     str(work / f"{name}.pas")], work)
        execute([str(units / "float_texts.exe"), str(work / "questions.txt"), str(units / "answers.txt")], work)
        answers = (units / "answers.txt").read_text("ascii").split("\n")[:-1]
        if len(answers) != len(asked):
            raise SystemExit(f"FAIL {mode}: {len(answers)} answers to {len(asked)} questions")
        total, wrong, shown = Counter(), Counter(), Counter()
        for (what, question, expected), answer in zip(asked, answers):
            total[what] += 1
            if answer != expected:
                wrong[what] += 1
                if wrong[what] <= 3:
                    print(f"  {mode} {question[:100]}: {answer!r}, expected {expected!r}")
        for what in total:
            print(f"{'FAIL' if wrong[what] else 'PASS'} {mode} {what}: {wrong[what]} wrong of {total[what]}")
        lines = execute([str(units / "float_constants.exe")], work).splitlines()
        for line in lines[:-1]:
            way = " ".join(line.split()[:2])
            shown[way] += 1
            if shown[way] <= 3:
                print(f"  {mode} constant {line[:140]}")
        count = int(lines[-1].removeprefix("failures="))
        print(f"{'FAIL' if count else 'PASS'} {mode} constants of a source: {count} wrong of {len(constants)} texts "
              f"{dict(shown) if count else ''}")
        failures += sum(wrong.values()) + count
    print(f"FLOAT_TEXTS_GATE {'FAIL' if failures else 'OK'} questions={len(asked)} constants={len(constants)} "
          f"failures={failures}")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
