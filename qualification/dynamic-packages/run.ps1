param(
  [string]$Compiler = (Join-Path $PSScriptRoot `
    '..\..\toolchain\bin\x86_64-win64\ppcx64.exe'),
  [string]$Config = (Join-Path $PSScriptRoot `
    '..\..\toolchain\bin\x86_64-win64\moon-base.cfg'),
  [Parameter(Mandatory = $true)]
  [ValidatePattern('^[A-Za-z0-9._-]+$')][string]$RunId
)

# Win64 dynamic packages: build every stage in dependency order, then run the
# hosts and check their exit codes and the lines they must print.
#
# Build order is part of the contract:
#   1. units contained in a package are compiled first, without -FP
#   2. the package (.dpk) is built next and yields <name>.fpl + <name>.fcp
#   3. only hosts consume packages (-FP)
# A host that uses a contained unit without consuming its package links its
# own copy of the class; cross-package `is` then silently returns False. The
# runner derives -FP from each host's `uses` clause so that cannot happen.
#
# Package symbol search (-Fp) is given through the per-stage configuration
# file, which is the path the compiler reads for package directories.

$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$Compiler = (Resolve-Path -LiteralPath $Compiler).Path
$Config = (Resolve-Path -LiteralPath $Config).Path
$Run = Join-Path $Root "qualification\suite\results\runs\$RunId\dynamic-packages"

If (Test-Path -LiteralPath $Run) { throw "run already exists: $Run" }
New-Item -ItemType Directory -Path $Run | Out-Null

$script:Failures = New-Object System.Collections.Generic.List[string]

function Add-Failure([string]$Message) {
  $script:Failures.Add($Message)
  Write-Host "  [FAIL] $Message"
}

function Invoke-Compiler([string]$Stage, [string]$What, [string[]]$Arguments) {
  $Log = Join-Path $Stage ("compile-" + ($What -replace '[^A-Za-z0-9._-]', '_') + '.log')
  Push-Location $Stage
  try {
    & $Compiler -n '@local.cfg' -vq @Arguments *> $Log
    return $LASTEXITCODE
  } finally {
    Pop-Location
  }
}

function Build-Ok([string]$Stage, [string]$What, [string[]]$Arguments) {
  If ((Invoke-Compiler $Stage $What $Arguments) -ne 0) {
    Get-Content -LiteralPath (Join-Path $Stage ("compile-" + ($What -replace '[^A-Za-z0-9._-]', '_') + '.log')) |
      Select-String -Pattern 'Error|Fatal' | Select-Object -First 8 |
      ForEach-Object { Write-Host "      $_" }
    throw "$(Split-Path -Leaf $Stage)/$What did not compile"
  }
}

function Build-Rejected([string]$Stage, [string]$What, [string]$Message, [string[]]$Arguments) {
  $Code = Invoke-Compiler $Stage $What $Arguments
  $Log = Get-Content -Raw -LiteralPath (Join-Path $Stage ("compile-" + ($What -replace '[^A-Za-z0-9._-]', '_') + '.log'))
  If ($Code -eq 0) {
    Add-Failure "$(Split-Path -Leaf $Stage)/$What compiled but must be rejected with $Message"
  } ElseIf ($Log -notmatch $Message) {
    Add-Failure "$(Split-Path -Leaf $Stage)/$What was rejected, but not with $Message"
  } Else {
    Write-Host "  [OK]   $What rejected with $Message"
  }
}

function Test-Host([string]$Stage, [string]$Exe, [int]$ExitCode, [string[]]$Lines, [string[]]$Arguments = @()) {
  $Log = Join-Path $Stage ($Exe + '.run.log')
  Push-Location $Stage
  try {
    & ".\$Exe" @Arguments *> $Log
    $Code = $LASTEXITCODE
  } finally {
    Pop-Location
  }
  $Text = Get-Content -Raw -LiteralPath $Log
  If ($null -eq $Text) { $Text = '' }
  If ($Code -ne $ExitCode) {
    Add-Failure "$(Split-Path -Leaf $Stage)/$Exe exited $Code, expected $ExitCode"
    return $Text
  }
  foreach ($Line in $Lines) {
    If (-not $Text.Contains($Line)) {
      Add-Failure "$(Split-Path -Leaf $Stage)/$Exe did not print '$Line'"
      return $Text
    }
  }
  Write-Host "  [OK]   $Exe exit $Code"
  return $Text
}

# Exactly these lines, in this order.
function Test-Lines([string]$Stage, [string]$Exe, [string[]]$Lines) {
  $Text = Test-Host $Stage $Exe 0 @()
  $Printed = @($Text -split '\r?\n' | Where-Object { $_ -ne '' })
  for ($I = 0; $I -lt [Math]::Max($Printed.Count, $Lines.Count); $I++) {
    $Got = If ($I -lt $Printed.Count) { $Printed[$I] } Else { '' }
    $Want = If ($I -lt $Lines.Count) { $Lines[$I] } Else { '' }
    If ($Got -cne $Want) {
      Add-Failure "$(Split-Path -Leaf $Stage)/$Exe line $($I + 1) is '$Got', expected '$Want'"
      return
    }
  }
}

function New-Stage([string]$Name) {
  $Stage = Join-Path $Run $Name
  New-Item -ItemType Directory -Path $Stage | Out-Null
  Copy-Item -Path (Join-Path $PSScriptRoot "$Name\*") -Destination $Stage
  @(
    "#INCLUDE $Config",
    '-Fp.',
    '-Fu.',
    '-FE.',
    '-FU.',
    '-FcUTF8'
  ) | Set-Content -LiteralPath (Join-Path $Stage 'local.cfg') -Encoding ascii
  Write-Host "--- $Name ---"
  return $Stage
}

# Build every package of a stage. $Packages is ordered by dependency; each
# entry is @(name, image base, contained units...).
function Build-Packages([string]$Stage, [object[]]$Packages) {
  Push-Location $Stage
  try {
    foreach ($Package in $Packages) {
      $Name = $Package[0]
      foreach ($Unit in ($Package | Select-Object -Skip 2)) {
        Build-Ok $Stage "$Unit.pas" @("$Unit.pas")
      }
      Build-Ok $Stage "$Name.dpk" @("-WB$($Package[1])", "$Name.dpk")
      foreach ($Ext in @('fpl', 'fcp')) {
        If (-not (Test-Path -LiteralPath "$Name.$Ext")) {
          Add-Failure "$(Split-Path -Leaf $Stage)/$Name.dpk produced no $Name.$Ext"
        }
      }
      Write-Host "  [OK]   $Name.fpl"
    }
  } finally {
    Pop-Location
  }
}

# Build a host with -FP for rtlpkg and for every package whose contained
# unit appears in the host's uses clause.
function Build-Host([string]$Stage, [string]$Source, [object[]]$Packages, [string[]]$Extra = @()) {
  Push-Location $Stage
  try {
    $Text = Get-Content -Raw -LiteralPath $Source
    $Arguments = @('-FPrtlpkg')
    foreach ($Package in $Packages) {
      If ($Package[0] -eq 'rtlpkg') { continue }
      foreach ($Unit in ($Package | Select-Object -Skip 2)) {
        If ($Text -match "(?m)^\s*$Unit\s*[,;]") {
          $Arguments += "-FP$($Package[0])"
          break
        }
      }
    }
    Build-Ok $Stage $Source ($Arguments + $Extra + @($Source))
  } finally {
    Pop-Location
  }
}

function Test-PackageFlags([string]$Stage, [string]$Library, [int]$Expected) {
  $Text = Test-Host $Stage 'Probe.exe' 0 @() @($Library)
  $Match = [regex]::Match($Text, 'PACKAGEFLAGS\s*=\s*(\d+)')
  If (-not $Match.Success) {
    Add-Failure "Probe $Library printed no PACKAGEFLAGS"
  } ElseIf ([int]$Match.Groups[1].Value -ne $Expected) {
    Add-Failure "Probe $Library PACKAGEFLAGS = $($Match.Groups[1].Value), expected $Expected"
  }
}

try {
  # Stage 1: a package that requires the RTL package imports from it.
  $Stage = New-Stage 'stage1'
  $Packages = @(@('rtlpkg', '110000000'), @('TestPkg', '120000000', 'PkgUnit'))
  Build-Packages $Stage $Packages
  Build-Host $Stage 'host.pas' $Packages
  Test-Host $Stage 'host.exe' 0 @('hello from package', 'host ok') | Out-Null

  # Stage 2: inheritance, virtual dispatch, is/as across two packages.
  $Stage = New-Stage 'stage2'
  $Packages = @(@('rtlpkg', '110000000'), @('CommonPkg', '120000000', 'BaseUnit'),
    @('SalesPkg', '130000000', 'SalesUnit'))
  Build-Packages $Stage $Packages
  Build-Host $Stage 'host2.pas' $Packages
  Test-Host $Stage 'host2.exe' 0 @('sales(base:acme)', 'host2 ok') | Out-Null
  # a published field whose class lives in a package
  Build-Host $Stage 'host_fields.pas' $Packages
  Test-Host $Stage 'host_fields.exe' 0 @('host_fields ok') | Out-Null

  # Stage 3: unit initialization inside a load-time package.
  $Stage = New-Stage 'stage3'
  $Packages = @(@('rtlpkg', '110000000'), @('CommonPkg', '120000000', 'InitUnit'))
  Build-Packages $Stage $Packages
  Build-Host $Stage 'host3.pas' $Packages
  Test-Host $Stage 'host3.exe' 0 @() | Out-Null

  # Stage 3rt: run-time LoadPackage/GetClass/UnloadPackage.
  $Stage = New-Stage 'stage3rt'
  $Packages = @(@('rtlpkg', '110000000'), @('CommonPkg', '120000000', 'SharedIntf'),
    @('SalesPkg', '130000000', 'SalesUnit'), @('LazyPkg', '140000000', 'LazyUnit'),
    @('PlainPkg', '150000000', 'PlainUnit'))
  Build-Packages $Stage $Packages
  foreach ($H in @('host5', 'host6', 'host7', 'host10', 'host11', 'host12')) {
    Build-Host $Stage "$H.pas" $Packages
  }
  Test-Host $Stage 'host5.exe' 0 @() | Out-Null
  Test-Host $Stage 'host6.exe' 0 @('host6 ok') | Out-Null
  Test-Host $Stage 'host7.exe' 0 @() | Out-Null
  Test-Host $Stage 'host10.exe' 0 @() | Out-Null
  Test-Host $Stage 'host11.exe' 0 @() | Out-Null
  Test-Host $Stage 'host12.exe' 0 @() | Out-Null

  # Stage 4: package kinds, PACKAGEFLAGS, design-time registration, unload.
  $Stage = New-Stage 'stage4'
  $Packages = @(@('rtlpkg', '110000000'), @('BasePkg', '120000000', 'BaseRegUnit'),
    @('RegPkg', '130000000', 'RegUnit', 'RegUnit2'), @('Reg2Pkg', '140000000', 'Reg2Unit'),
    @('RunPkg', '150000000', 'PlainUnit'), @('DirOk', '160000000'), @('DirRun', '170000000'))
  Build-Packages $Stage $Packages
  Push-Location $Stage
  try {
    Build-Rejected $Stage 'DirBad.dpk' '13030' @('-WB180000000', 'DirBad.dpk')
    Build-Rejected $Stage 'Host1.pas' '13031' @('-FPDirOk', 'Host1.pas')
    If (Test-Path -LiteralPath 'Host1.exe') {
      Add-Failure 'stage4/Host1.exe exists although linking a design-only package must fail'
    }
  } finally {
    Pop-Location
  }
  # host13/host14 link rtlpkg only: linking BasePkg would pin it and the
  # dependency-unmap case they cover would not happen.
  foreach ($H in @('host13', 'host14', 'Probe')) {
    Build-Ok $Stage "$H.pas" @('-FPrtlpkg', "$H.pas")
  }
  Test-PackageFlags $Stage 'DirOk.fpl' 1
  Test-PackageFlags $Stage 'DirRun.fpl' 0
  Test-PackageFlags $Stage 'RunPkg.fpl' 2
  Test-Host $Stage 'host13.exe' 0 @() | Out-Null
  Test-Host $Stage 'host14.exe' 0 @() | Out-Null

  # Stage 5: versioned package names (LIBSUFFIX/LIBPREFIX). The library keeps
  # the package extension, and a package that requires another names the
  # versioned file in its import.
  $Stage = New-Stage 'stage5'
  Push-Location $Stage
  try {
    Build-Ok $Stage 'rtlpkg.dpk' @('-WB110000000', 'rtlpkg.dpk')
    Build-Ok $Stage 'BaseVerUnit.pas' @('BaseVerUnit.pas')
    Build-Ok $Stage 'BaseVerPkg.dpk' @('-WB120000000', 'BaseVerPkg.dpk')
    Build-Ok $Stage 'PlugVerUnit.pas' @('PlugVerUnit.pas')
    Build-Ok $Stage 'PlugVerPkg.dpk' @('-WB130000000', 'PlugVerPkg.dpk')
    foreach ($File in @('BaseVerPkg42.fpl', 'BaseVerPkg.fcp', 'xPlugVerPkg42.fpl', 'PlugVerPkg.fcp')) {
      If (-not (Test-Path -LiteralPath $File)) { Add-Failure "stage5 produced no $File" }
    }
    foreach ($File in @('BaseVerPkg42.dll', 'xPlugVerPkg42.dll')) {
      If (Test-Path -LiteralPath $File) { Add-Failure "stage5 produced ${File}: a versioned package lost its extension" }
    }
    Write-Host '  [OK]   BaseVerPkg42.fpl, xPlugVerPkg42.fpl'
    Build-Ok $Stage 'host15.pas' @('-FPrtlpkg', '-FPBaseVerPkg', 'host15.pas')
  } finally {
    Pop-Location
  }
  Test-Host $Stage 'host15.exe' 0 @('plugin(base)', 'host15 ok') | Out-Null

  # Stage 6: an RTL package with Rtti and the generic collections, and a
  # package using them: generic lists, a managed record, Rtti, a kernel32
  # routine System also imports. Each used to fail: the RTL package did not
  # link (FPC_RTTITYPETABLES), the other one imported System symbols the RTL
  # package does not export and did not load.
  $Stage = New-Stage 'stage6'
  $Packages = @(
    @('rtlpkg', '110000000'),
    @('GenPkg', '120000000', 'GenUnit'))
  Build-Packages $Stage $Packages
  Build-Host $Stage 'host16.pas' $Packages
  Test-Host $Stage 'host16.exe' 0 @('2 info 2 TItem 1', 'host16 ok') | Out-Null

  # Stage 7: a class field of a record with a management operator from another package (the
  # operator is imported), and an enum declared in a class, read back from the package's ppu.
  $Stage = New-Stage 'stage7'
  $Packages = @(
    @('rtlpkg', '110000000'),
    @('MopPkg', '130000000', 'MopUnit'))
  Build-Packages $Stage $Packages
  Build-Host $Stage 'host17.pas' $Packages
  Test-Host $Stage 'host17.exe' 0 @('7 TRUE', 'host17 ok') | Out-Null

  # Stage 8: a specialization made only in a unit's implementation (TProc<TObject>) is reused by
  # the host: its RTTI is exported by the package.
  $Stage = New-Stage 'stage8'
  $Packages = @(
    @('rtlpkg', '110000000'),
    @('SpecPkg', '130000000', 'GenBase', 'SpecUnit'),
    @('UsePkg', '140000000', 'UseUnit'))
  Build-Packages $Stage $Packages
  Build-Host $Stage 'host18.pas' $Packages
  Test-Host $Stage 'host18.exe' 0 @('2 1 TRUE', 'host18 ok') | Out-Null

  # Stage 9: a business package's form. {$R *.form} links the form file as the resource named as its class
  # (fpcres's form reader, FORMFILE its file's name); -Fa makes the registering unit (lumi's) a contained unit,
  # so a host that only loads the package finds the class by name; unloading takes both away.
  $Stage = New-Stage 'stage9'
  Build-Packages $Stage @(, @('rtlpkg', '110000000'))
  Build-Ok $Stage 'FormUnit.pas' @('FormUnit.pas')
  Build-Ok $Stage 'FormReg.pas' @('FormReg.pas')
  Build-Ok $Stage 'FormPkg.dpk' @('-WB150000000', '-FaFormReg', 'FormPkg.dpk')
  Build-Ok $Stage 'host19.pas' @('-FPrtlpkg', 'host19.pas')
  Test-Host $Stage 'host19.exe' 0 @('host19 ok') | Out-Null

  # Stage 10: an inline property getter whose body automatic inlining took through routines of the
  # implementation: what the innermost calls is exported, so another package reads the property. And a
  # thread variable of a package with debug information ({$D+}): its location goes through the import table.
  $Stage = New-Stage 'stage10'
  $Packages = @(
    @('rtlpkg', '110000000'),
    @('PoolPkg', '130000000', 'PoolUnit'),
    @('ReadPkg', '140000000', 'ReadUnit'))
  Build-Packages $Stage $Packages
  Build-Host $Stage 'host20.pas' $Packages
  Test-Host $Stage 'host20.exe' 0 @('40 1', 'host20 ok') | Out-Null

  # Stage 11: a method given as a method reference, whose result is a managed record of another package: the
  # Invoke made for it reaches the record's init table through the import.
  $Stage = New-Stage 'stage11'
  $Packages = @(
    @('rtlpkg', '110000000'),
    @('AnswerPkg', '130000000', 'AnswerUnit'),
    @('SendPkg', '140000000', 'SendUnit'))
  Build-Packages $Stage $Packages
  Build-Host $Stage 'host21.pas' $Packages
  Test-Host $Stage 'host21.exe' 0 @('sent 7', 'host21 ok') | Out-Null

  # Stage 12: a package loaded while the program runs. The threadvars of its units get places of their own
  # (System's RegisterUnitThreadvars, from LoadPackage) - in the loading thread, in one made after, in one that
  # ran before - also those of a unit without initialization; what it added with AddExitProc runs when it is
  # unloaded and not at the program's end.
  $Stage = New-Stage 'stage12'
  Build-Packages $Stage @(
    @('rtlpkg', '110000000'),
    @('LatePkg', '130000000', 'LateQuiet', 'LateUnit'))
  Build-Ok $Stage 'host22.pas' @('-FPrtlpkg', 'host22.pas')
  $Round = @('late 1 2 kept TRUE TRUE', 'quiet 1 2 1 2', 'thread 00 56 main 1 2', 'early thread 1 2',
    'exit procedure', 'late gone kept', 'unloaded')
  Test-Host $Stage 'host22.exe' 0 ($Round + $Round + @('host22 ok')) | Out-Null

  # Stage 13: specializations that are no class, record or interface, made only in a unit's implementation - a
  # dynamic array of a method pointer (TArray<TNotifyEvent>), one made for an inline variable, a procedural
  # type - and a generic class there: the host reuses those of UsePkg's interface and finds their symbols in
  # ImplPkg first, which exports them.
  $Stage = New-Stage 'stage13'
  $Packages = @(
    @('rtlpkg', '110000000'),
    @('ImplPkg', '130000000', 'GenBox', 'ImplUnit'),
    @('UsePkg', '140000000', 'UseUnit'))
  Build-Packages $Stage $Packages
  Build-Host $Stage 'host23.pas' $Packages
  Test-Host $Stage 'host23.exe' 0 @('4 3 2 2 5 0 3 TRUE', 'host23 ok') | Out-Null

  # Stage 14: typed constants with a resourcestring or a WideString value. In packages the host is linked with
  # (undefined symbols RESSTRINITS_$<unit>, WIDEINITS_$<unit>), one of them over a resourcestring of another
  # package; in a package loaded while it runs, whose constants were empty. They have their values before the
  # initialization and follow SetResourceStrings, as in the same program without packages (plain24).
  $Stage = New-Stage 'stage14'
  $Packages = @(
    @('rtlpkg', '110000000'),
    @('TextPkg', '130000000', 'TextUnit', 'QuietUnit'),
    @('UserPkg', '140000000', 'UserUnit'),
    @('LatePkg', '150000000', 'LateQuiet', 'LateUnit'))
  Build-Packages $Stage $Packages
  Build-Host $Stage 'host24.pas' $Packages
  Build-Ok $Stage 'plain24.pas' @('plain24.pas')
  $Same = @('start: onetwowide',
    'default: one one two wide hidden two', 'default user: one w1 user w2', 'default host: host one user hostwide',
    'set: +one +one +two wide hidden +two', 'set user: +one w1 +user w2', 'set host: +host +one +user hostwide',
    'unit: -one -one -two wide hidden -two', 'unit user: -one w1 +user w2', 'unit host: +host -one +user hostwide')
  $Round = @('late init: late -one latewide latehidden', 'late: late late -one latewide latehidden',
    'late: +late +late +one latewide latehidden', 'late: -late -late +one latewide latehidden', 'reset: one',
    'late: late late -one latewide latehidden', 'late end: late latewide',
    'late init: late -one latewide latehidden', 'late: late late -one latewide latehidden',
    'late end: late latewide', 'unloaded +one +one changed')
  Test-Lines $Stage 'plain24.exe' ($Same + @('plain24 ok'))
  Test-Lines $Stage 'host24.exe' ($Same + $Round + $Round + @('late init: late -one latewide latehidden',
    'late: +late +late +one latewide latehidden', 'host24 ok'))

  # Stage 15: HInstance is the package a unit is in and MainInstance the program: in packages the host is linked
  # with, in packages loaded while it runs, in a library with everything of its own and in a program without
  # packages. An inline routine keeps the value of the unit it is written in, a specialization has that of the
  # image it is made in (measured with Delphi 13).
  $Stage = New-Stage 'stage15'
  $Packages = @(
    @('rtlpkg', '110000000'),
    @('OwnPkg', '130000000', 'OwnUnit'),
    @('UsePkg', '140000000', 'UseUnit'))
  Build-Packages $Stage $Packages
  Build-Host $Stage 'host25.pas' $Packages
  Build-Ok $Stage 'host26.pas' @('-FPrtlpkg', 'host26.pas')
  Build-Ok $Stage 'plain25.pas' @('plain25.pas')
  Build-Ok $Stage 'lib25.pas' @('lib25.pas')
  function Get-ModuleLines([string]$Own, [string]$Use, [string]$Main) {
    @("own $Own sysinit $Own init $Own thread $Own asm $Own const $Own class $Own", "resource TRUE main $Main",
      "use $Use inline $Own record $Own address $Own generic $Use $Use",
      "changed TRUE use $(If ($Own -eq $Use) { 'TRUE' } Else { 'FALSE' }) main $Main")
  }
  Test-Lines $Stage 'plain25.exe' (@('init plain25.exe main plain25.exe', 'program TRUE') +
    (Get-ModuleLines 'plain25.exe' 'plain25.exe' 'plain25.exe') + @('final plain25.exe'))
  Test-Lines $Stage 'host25.exe' (@('init UsePkg.fpl main host25.exe', 'program TRUE') +
    (Get-ModuleLines 'OwnPkg.fpl' 'UsePkg.fpl' 'host25.exe') + @('final UsePkg.fpl'))
  Test-Lines $Stage 'host26.exe' (@('init UsePkg.fpl main host26.exe', 'final UsePkg.fpl', 'init lib25.dll main 0',
    'library lib25.dll') + (Get-ModuleLines 'lib25.dll' 'lib25.dll' '0') + @('final lib25.dll', 'program TRUE'))
} catch {
  Add-Failure $_.Exception.Message
}

If ($script:Failures.Count -gt 0) {
  $script:Failures | Set-Content -LiteralPath (Join-Path $Run 'failures.txt') -Encoding utf8
  Write-Host "dynamic-packages: $($script:Failures.Count) failure(s); logs in $Run"
  exit 1
}
Write-Host "dynamic-packages: all checks passed; logs in $Run"
