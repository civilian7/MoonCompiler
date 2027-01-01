#!/usr/bin/env python3
"""Makes the folder a linker on another system needs to link x86_64-linux programs.

    make_sysroot.py OUTPUT [library ...]

Run on the Linux whose glibc the programs are for. Of each shared library only the names, versions, types and sizes of
what it exports are taken: the files written hold no code of glibc or gcc and cannot be run against. The start files
(crti.o ...) come from crt.s next to this script. Needs readelf, as and ld.
"""
import os
import re
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
# the name -l finds, the library's own name
LIBRARIES = [("libc.so.6", "libc.so.6"), ("ld-linux-x86-64.so.2", "ld-linux-x86-64.so.2"), ("libm.so", "libm.so.6"),
             ("libgcc_s.so", "libgcc_s.so.1"), ("libffi.so", "libffi.so.8"), ("libcrypt.so", "libcrypt.so.2")]
# in libc.so.6 since glibc 2.34; -l must still find something
EMPTY = ["libpthread.a", "libdl.a", "librt.a", "libutil.a"]
FOLDERS = ["/usr/lib64", "/lib64", "/usr/lib/x86_64-linux-gnu", "/lib/x86_64-linux-gnu"]


def run(*command, **more):
    return subprocess.run(command, check=True, stdout=subprocess.PIPE, universal_newlines=True, **more).stdout


def exports(path):
    """(name, version, type, size) of what a program linked today gets: the default versions."""
    for line in run("readelf", "-W", "--dyn-syms", path).splitlines():
        field = line.split()
        if len(field) < 8 or not field[0].rstrip(":").isdigit() or field[6] == "UND":
            continue
        size, kind, binding, name = int(field[2], 0), field[3], field[4], field[7]
        if binding == "LOCAL" or kind not in ("FUNC", "OBJECT", "NOTYPE", "TLS", "IFUNC"):
            continue
        name, _, version = name.partition("@")
        if version and not version.startswith("@"):
            continue  # an old version, for programs linked long ago
        version = version.lstrip("@")
        if "PRIVATE" in version or (field[6] == "ABS" and size == 0):
            continue  # the libraries' own business, and the versions themselves
        yield name, version, "FUNC" if kind == "IFUNC" else kind, size


def stub(source, target, soname, work):
    found = sorted(set(exports(source)))
    text, versions = ['.section .note.GNU-stack,"",@progbits'], {}
    for number, (name, version, kind, size) in enumerate(found):
        label = "s%d" % number if version else name
        section, elf_type = {"FUNC": (".text", "function"), "NOTYPE": (".text", "notype"), "OBJECT": (".bss", "object"),
                             "TLS": ('.section .tbss,"awT",@nobits', "tls_object")}[kind]
        data = kind in ("OBJECT", "TLS")
        text += [section, ".balign %d" % (32 if data and size >= 32 else 8), ".globl " + label,
                 ".type %s,@%s" % (label, elf_type), ".size %s,%d" % (label, size), label + ":",
                 ".skip %d" % (max(size, 1) if data else 1)]
        if version:
            text.append(".symver %s,%s@@@%s" % (label, name, version))
            versions.setdefault(version, []).append(name)
    base = os.path.join(work, soname)
    with open(base + ".s", "w") as f:
        f.write("\n".join(text) + "\n")
    script = []
    for version in sorted(versions, key=lambda v: [int(n) for n in re.findall(r"\d+", v)]):
        script.append("%s { global: %s };" % (version, " ".join('"%s";' % name for name in versions[version])))
    with open(base + ".map", "w") as f:
        f.write("\n".join(script) + "\n")
    run("as", "-o", base + ".o", base + ".s")
    command = ["ld", "-shared", "-soname", soname, "--hash-style=gnu", "-z", "noexecstack", "-s", "-o", target, base + ".o"]
    if script:
        command[2:2] = ["--version-script", base + ".map"]
    run(*command)
    for suffix in (".s", ".map", ".o"):
        os.remove(base + suffix)
    missing = set((n, v) for n, v, _, _ in found) ^ set((n, v) for n, v, _, _ in exports(target))
    if missing:
        raise SystemExit("%s: not the same names: %s" % (soname, sorted(missing)[:10]))
    return len(found)


def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    out = os.path.join(os.path.abspath(sys.argv[1]), "usr", "lib64")
    os.makedirs(out)
    libraries = LIBRARIES + [(re.sub(r"\.so\..*", ".so", name), name) for name in sys.argv[2:]]
    for name, soname in libraries:
        source = next((os.path.join(folder, soname) for folder in FOLDERS if os.path.exists(os.path.join(folder, soname))), None)
        if source is None:
            raise SystemExit("%s is not on this system" % soname)
        print("%-24s %5d names" % (name, stub(source, os.path.join(out, name), soname, out)))
    with open(os.path.join(out, "libc.so"), "w") as f:
        f.write("OUTPUT_FORMAT(elf64-x86-64)\nGROUP ( -l:libc.so.6 AS_NEEDED ( -l:ld-linux-x86-64.so.2 ) )\n")
    # a package names the program loader by its full path
    root = os.path.join(os.path.abspath(sys.argv[1]), "lib64")
    os.mkdir(root)
    shutil.copy(os.path.join(out, "ld-linux-x86-64.so.2"), root)
    for name in EMPTY:
        with open(os.path.join(out, name), "wb") as f:
            f.write(b"!<arch>\n")
    for name in ("crti", "crtn", "crtbegin", "crtbeginS", "crtend", "crtendS"):
        run("as", "--defsym", name + "=1", "-o", os.path.join(out, name + ".o"), os.path.join(HERE, "crt.s"))
    glibc = run("ldd", "--version").splitlines()[0]
    with open(os.path.join(out, "..", "..", "README"), "w") as f:
        f.write("Names and versions of the shared libraries of %s, without their code. Made by\n"
                "scripts/linux-target/make_sysroot.py. For linking only.\n" % glibc)


main()
