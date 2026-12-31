#requires -Version 5.1
<#
.SYNOPSIS
Adds the x86_64-linux target to a Windows toolchain.

.DESCRIPTION
Copies the folder make_target.sh made into the toolchain, then builds a program with it. Programs are built with
fpc.exe -Tlinux; everything the toolchain does for Windows stays as it is.

.PARAMETER Source
The folder made by make_target.sh. Its Linux toolchain and this one have to be built from the same commit.

.PARAMETER Toolchain
The Windows toolchain. The default is the one of this checkout.
#>
param(
  [Parameter(Mandatory)] [string]$Source,
  [string]$Toolchain = (Join-Path $PSScriptRoot '..\..\toolchain')
)
$ErrorActionPreference = 'Stop'
$Source = (Resolve-Path -LiteralPath $Source).Path
$Toolchain = (Resolve-Path -LiteralPath $Toolchain).Path
$bin = Join-Path $Toolchain 'bin\x86_64-win64'
foreach ($needed in @('units\x86_64-linux', 'units-release\x86_64-linux', 'sysroot\x86_64-linux\usr\lib64\libc.so',
    'bin\x86_64-win64\x86_64-linux-ld.exe')) {
  If (-not (Test-Path -LiteralPath (Join-Path $Source $needed))) {
    throw "$Source has no $needed"
  }
}
If (-not (Select-String -LiteralPath (Join-Path $bin 'fpc.cfg') -SimpleMatch '#IFDEF LINUX' -Quiet)) {
  throw "$bin\fpc.cfg has no settings for Linux: the toolchain is older than this script"
}
foreach ($old in @('units\x86_64-linux', 'units-release\x86_64-linux', 'sysroot\x86_64-linux')) {
  Remove-Item -LiteralPath (Join-Path $Toolchain $old) -Recurse -Force -ErrorAction SilentlyContinue
}
Copy-Item -Path (Join-Path $Source '*') -Destination $Toolchain -Recurse -Force

$check = Join-Path $Toolchain "linux-target-check.$PID"
New-Item -ItemType Directory -Path $check | Out-Null
try {
  $program = Join-Path $check 'check.dpr'
  Set-Content -LiteralPath $program -Encoding Ascii -Value @(
    'program check;', 'uses cthreads, SysUtils, Classes;', 'begin', "  WriteLn(Format('%d', [42]));", 'end.')
  foreach ($profile in @('-dDEBUG', '-dRELEASE')) {
    $output = & (Join-Path $bin 'fpc.exe') -Tlinux $profile "-FU$check" "-FE$check" $program 2>&1
    If ($LASTEXITCODE -ne 0) {
      throw "the target was copied but does not work ($profile):`n$($output -join "`n")"
    }
  }
} finally {
  Remove-Item -LiteralPath $check -Recurse -Force
}
Write-Output "x86_64-linux added to $Toolchain"
