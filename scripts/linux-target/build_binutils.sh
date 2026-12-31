#!/bin/bash
# Builds GNU ld, strip and objcopy for x86_64-linux files as Windows programs.
#
#     build_binutils.sh OUTPUT [binutils-2.47.tar.xz]
#
# Run on Linux with gcc, make and a mingw-w64 gcc (Fedora, EPEL: mingw64-gcc mingw64-winpthreads-static;
# Debian: gcc-mingw-w64-x86-64). Without the archive it is downloaded from ftp.gnu.org.
set -euo pipefail
version=2.47
sha256=154ab23b60070e8f27013c22977f1129425d67d1e8acd6e13010e617811e4cff
[[ $# -ge 1 ]] || { sed -n '2,8p' "$0"; exit 2; }
mkdir -p "$1"; output=$(realpath "$1")
archive=${2:+$(realpath "$2")}
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
if [[ -z "$archive" ]]; then
  archive=$work/binutils-$version.tar.xz
  curl -fsSL -o "$archive" "https://ftp.gnu.org/gnu/binutils/binutils-$version.tar.xz"
fi
echo "$sha256  $archive" | sha256sum -c --quiet
tar -C "$work" -xf "$archive"
# Windows' stat gives every file the number 0, so ld takes two linker scripts (the compiler's and libc.so) for one
sed -i 's/&& SAME_INODE (sbuf1, sbuf2))/\&\& sbuf1.st_ino != 0 &/' "$work/binutils-$version/ld/ldfile.c"
grep -q 'sbuf1.st_ino != 0 && SAME_INODE' "$work/binutils-$version/ld/ldfile.c"
# File names are UTF-8, as the compiler writes them into the linker script; bfd reads them in the user's code page. The
# manifest makes UTF-8 the code page of the arguments and of every other file function too (Windows 10 1903 and later).
sed -i 's/const unsigned int cp = ___lc_codepage_func ();/const unsigned int cp = CP_UTF8;/' "$work/binutils-$version/bfd/bfdio.c"
[[ $(grep -c 'cp = CP_UTF8;' "$work/binutils-$version/bfd/bfdio.c") -eq 2 ]]
mkdir "$work/build"; cd "$work/build"
cat > utf8.manifest <<'XML'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0"><application xmlns="urn:schemas-microsoft-com:asm.v3"><windowsSettings><activeCodePage xmlns="http://schemas.microsoft.com/SMI/2019/WindowsSettings">UTF-8</activeCodePage></windowsSettings></application></assembly>
XML
echo '1 24 "utf8.manifest"' | x86_64-w64-mingw32-windres -o "$work/utf8.o"
quiet() { "$@" > "$work/log" 2>&1 || { tail -20 "$work/log" >&2; exit 1; }; }
quiet "../binutils-$version/configure" --host=x86_64-w64-mingw32 --target=x86_64-linux-gnu --prefix=/ld \
  --disable-nls --disable-gdb --disable-gprofng --disable-gprof --disable-gold --disable-plugins --disable-shared \
  --disable-werror --without-zstd --enable-default-hash-style=gnu CFLAGS=-O2 LDFLAGS='-static -s'
quiet make -j"$(nproc)" MAKEINFO=true all-bfd all-opcodes all-libiberty all-libctf all-libsframe configure-ld configure-binutils
# libtool drops -static, not -all-static
quiet make -j"$(nproc)" MAKEINFO=true LDFLAGS="-all-static -s -Wl,$work/utf8.o" -C ld
quiet make -j"$(nproc)" MAKEINFO=true LDFLAGS="-all-static -s -Wl,$work/utf8.o" -C binutils strip-new.exe objcopy.exe
cp ld/ld-new.exe "$output/x86_64-linux-ld.exe"
cp binutils/strip-new.exe "$output/x86_64-linux-strip.exe"
cp binutils/objcopy.exe "$output/x86_64-linux-objcopy.exe"
cp "../binutils-$version/COPYING3" "$output/BINUTILS-GPL3.txt"
for tool in ld strip objcopy; do
  if x86_64-w64-mingw32-objdump -p "$output/x86_64-linux-$tool.exe" | grep 'DLL Name' | grep -vqiE 'kernel32|msvcrt|api-ms-win|ucrtbase'; then
    echo "x86_64-linux-$tool.exe needs a DLL Windows does not have" >&2; exit 1
  fi
  if ! grep -q activeCodePage "$output/x86_64-linux-$tool.exe"; then
    echo "x86_64-linux-$tool.exe has no manifest" >&2; exit 1
  fi
done
