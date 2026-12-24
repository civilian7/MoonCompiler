{ %OPT=-O2 }
program tsetduplicate1;

{ An element given twice in a set constructor, alone or within a range: Delphi takes it }

{$ifdef FPC}{$mode delphi}{$endif}

const
  VK_DELETE = 46;
  Marks: set of AnsiChar = ['a', 'a', 'a'..'c', 'b'];

type
  TColor = (Red, Green, Blue);

procedure Check(ACondition: Boolean; ACode: Integer);
begin
  if not ACondition then
    Halt(ACode);
end;

function IsPoint(AKey: AnsiChar): Boolean;
begin
  Result := AKey in ['.', AnsiChar(VK_DELETE), '.'];
end;

function IsDigit(AKey: WideChar): Boolean;
begin
  Result := AKey in ['0'..'9', '5', '3'..'7'];
end;

var
  Colors: set of TColor;
  Numbers: set of Byte;
begin
  Check(IsPoint('.') and not IsPoint(','), 1);
  Check(IsDigit('5') and IsDigit('0') and IsDigit('9') and not IsDigit('/') and not IsDigit(':'), 2);
  Check(Marks = ['a'..'c'], 3);
  Colors := [Red, Blue, Red];
  Check(Colors = [Red, Blue], 4);
  Numbers := [1, 1, 0..3, 255, 2];
  Check(Numbers = [0, 1, 2, 3, 255], 5);
  WriteLn('ok');
end.
