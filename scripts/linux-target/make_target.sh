#!/bin/bash
# Makes the folder that lets a Windows toolchain build programs for x86_64-linux.
#
#     make_target.sh TOOLCHAIN OUTPUT [binutils-2.47.tar.xz]
#
# TOOLCHAIN is the Linux toolchain of the same commit (./build compiler). Copied over a Windows toolchain
# (Add-LinuxTarget.ps1) it adds the units, the link libraries of this system and the GNU linker.
set -euo pipefail
[[ $# -ge 2 ]] || { sed -n '2,8p' "$0"; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
toolchain=$(realpath "$1"); output=$2
[[ ! -e "$output" ]] || { echo "$output exists" >&2; exit 1; }
mkdir -p "$output"; output=$(realpath "$output")
library=$(echo "$toolchain"/lib/fpc/[0-9]*)
target=x86_64-linux
for profile in units units-release; do
  mkdir -p "$output/$profile"
  cp -r "$library/$profile/$target" "$output/$profile/"
done
python3 -I "$here/make_sysroot.py" "$output/sysroot/$target"
bash "$here/build_binutils.sh" "$output/bin/x86_64-win64" "${@:3}"
mkdir -p "$output/share/doc/mooncompiler"
mv "$output/bin/x86_64-win64/BINUTILS-GPL3.txt" "$output/share/doc/mooncompiler/"
