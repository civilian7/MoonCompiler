program host21;

{$mode delphi}
{$apptype console}

uses
  AnswerUnit, SendUnit;

var
  Desk: TDesk;

begin
  Desk := TDesk.Create;
  Desk.Run;
  Desk.Free;
  WriteLn('host21 ok');
end.
