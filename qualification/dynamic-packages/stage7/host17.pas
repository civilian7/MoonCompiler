program host17;

{$mode delphi}

uses
  MopUnit;

begin
  with TGuarded.Create do
  try
    WriteLn(Read, ' ', Ord(Kind) = Ord(TGuarded.TKind.gkRead));
  finally
    Free;
  end;
  WriteLn('host17 ok');
end.
