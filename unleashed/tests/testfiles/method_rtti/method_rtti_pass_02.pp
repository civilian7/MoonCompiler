{ The same with the variable set: the program reads the RTTI of methods, so all of them stay. }
{ %TARGET=win64 }
{$MODE OBJFPC}{$H+}
program method_rtti_pass_02;

uses
  TypInfo;

{$RTTI EXPLICIT METHODS([vcPublic, vcPublished])}

var
  { as if the unit that reads the lists set it: nothing here does }
  ReadsMethods: Boolean; public name 'FPC_METHOD_RTTI_USED';

type
  {$M+}
  TThing = class
  public
    function Unused(A: Integer): string;
    function Called(A: Integer): Integer;
    procedure AlsoUnused;
  published
    procedure Clicked;
  end;

function TThing.Unused(A: Integer): string;
begin
  WriteLn('text only of the method nobody calls');
  Result := '';
end;

function TThing.Called(A: Integer): Integer;
begin
  Result := A + 1;
end;

procedure TThing.AlsoUnused;
begin
  WriteLn('another text of a method nobody calls');
end;

procedure TThing.Clicked;
begin
end;

function Has(const AText: string): Boolean;
var
  F: file;
  Data: AnsiString;
  OldMode: Byte;
begin
  OldMode := FileMode;
  FileMode := 0;
  Assign(F, ParamStr(0));
  Reset(F, 1);
  SetLength(Data, FileSize(F));
  BlockRead(F, Data[1], Length(Data));
  Close(F);
  FileMode := OldMode;
  Result := Pos(AText, Data) > 0;
end;

var
  Thing: TThing;
begin
  ReadsMethods := True;
  Thing := TThing.Create;
  if Thing.Called(1) <> 2 then
    Halt(1);
  if Thing.MethodAddress('Clicked') = nil then
    Halt(2);
  Thing.Free;
  { the names are put together here: written whole they would be found }
  if not Has('text only of the method ' + Copy('xnobody calls', 2, 20)) then
    Halt(3);
  if not Has('another text of a method ' + Copy('xnobody calls', 2, 20)) then
    Halt(4);
end.
