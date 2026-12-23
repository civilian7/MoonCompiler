program host20;

{$mode delphi}
{$apptype console}

uses
  PoolUnit, ReadUnit;

begin
  WriteLn(ReadFirst, ' ', Calls);
  if (ReadFirst = 40) and (Calls = 2) then
    WriteLn('host20 ok')
  else
    Halt(1);
end.
