{ %target=win64 }
{ %opt=-gl -gw3 }
program traiseline1;

{ The line of ExceptAddr is the raise's own, also when the raise is the first
  code of its line (it was the line before). }

{$mode objfpc}{$H+}

uses
  sysutils;

var
  Counter: Integer;

procedure Bottom(AKind: Integer);
begin
  Inc(Counter);
  if AKind = 0 then
    raise Exception.Create('x'); { line 20 }
  Inc(Counter);
  raise Exception.Create('y'); { line 22 }
end;

procedure Check(AKind, ALine: Integer);
var
  Text: string;
begin
  try
    Bottom(AKind);
  except
    Text := BackTraceStrFunc(ExceptAddr);
    if Pos(' line ' + IntToStr(ALine) + ' of ', Text) = 0 then
    begin
      WriteLn('expected line ', ALine, ': ', Text);
      Halt(1);
    end;
  end;
end;

begin
  Check(0, 20);
  Check(1, 22);
  WriteLn('ok');
end.
