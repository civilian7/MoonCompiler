program variant_hides_unit;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$mode unleashed}
{ The first part of a unit's dotted name is hidden by a Variant: warning 4145 at
  the lines marked so and at no other. }
uses
  variants, Hidden.Names, Hidden.Deep.Names;
type
  THolder = class
    Inner: OleVariant;
  end;
  TTable = class
  private
    FHidden: OleVariant;
  public
    procedure Run;
    property Hidden: OleVariant read FHidden;
  end;
  TPlain = class
    Hidden: Integer;
    procedure Run;
  end;
procedure RunInner(Hidden: THolder); forward;
procedure TTable.Run;
var
  V: Variant;
begin
  if VarIsEmpty(Hidden) then
    exit;
  V := Hidden.Names.Kind;  // warned
  V := Hidden.Deep.Names.Kind;  // warned
  V := Hidden.Other;
  V := Hidden.Other.Names;
  V := Self.Hidden.Names;
  V := FHidden.Names.Kind;
  RunInner(nil);
  {$WARN VARIANT_HIDES_UNIT OFF}
  V := Hidden.Names.Kind;
  {$WARN VARIANT_HIDES_UNIT ON}
end;
procedure RunInner(Hidden: THolder);
var
  V: Variant;
begin
  if Hidden = nil then
    exit;
  V := Hidden.Inner.Names;
  with Hidden do
    V := Inner.Names;
end;
procedure TPlain.Run;
begin
  Hidden := 1;
end;
var
  T: TTable;
begin
  T := TTable.Create;
  T.Run;
  T.Free;
  if Hidden.Names.Kind + Hidden.Deep.Names.Kind = 3 then
    WriteLn('VARIANT_HIDES_UNIT_OK');
end.
