program host24;

{$mode delphi}
{$modeswitch unicodestrings}
{$apptype console}

{ Typed constants with a resourcestring or a WideString value in packages: linked with the host (it did not link:
  Undefined symbol RESSTRINITS_$TEXTUNIT), and loaded while it runs. They have their values before the units'
  initialization, and follow SetResourceStrings as the program's own do. plain24 is the same without packages. }

uses
  SysUtils,
  TextUnit,
  QuietUnit,
  UserUnit;

{$i hostshow.inc}

var
  Package: HMODULE;
  Round: Integer;
begin
  ShowAll;
  Wide := 'changed';
  for Round := 1 to 2 do
  begin
    Package := LoadPackage('LatePkg.fpl');
    ShowLate;
    { a second time is harmless }
    InitializePackage(Package);
    SetResourceStrings(Translate, @Mark);
    ShowLate;
    SetUnitResourceStrings('LateUnit', Translate, @UnitMark);
    ShowLate;
    ResetResourceTables;
    WriteLn('reset: ', SFirst);
    SetUnitResourceStrings('TextUnit', Translate, @UnitMark);
    ShowLate;
    { finalized and initialized again in the same image }
    FinalizePackage(Package);
    InitializePackage(Package);
    ShowLate;
    UnloadPackage(Package);
    { nothing of the image is reached any more }
    SetResourceStrings(Translate, @Mark);
    WriteLn('unloaded ', SFirst, ' ', Names[0], ' ', string(Wide));
    SetUnitResourceStrings('TextUnit', Translate, @UnitMark);
  end;
  { still loaded at the program's end }
  LoadPackage('LatePkg.fpl');
  SetResourceStrings(Translate, @Mark);
  ShowLate;
  WriteLn('host24 ok');
end.
