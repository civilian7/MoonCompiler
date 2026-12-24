{ Delphi: a resourcestring in a routine, and a unary plus before a Variant }
{$mode delphi}
program tdelphilocalres1;

uses
  Variants;

function Local: string;
resourcestring
  SLocal = 'local';
  SOther = 'x';
begin
  Result := SLocal + SOther;
end;

var
  V: Variant;
  S: string;
begin
  if Local <> 'localx' then
    Halt(1);
  V := 'x';
  S := 'a' + + V;
  if S <> 'ax' then
    Halt(2);
  V := 5;
  if + V <> 5 then
    Halt(3);
  WriteLn('ok');
end.
