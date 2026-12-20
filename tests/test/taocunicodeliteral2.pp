{ Without the unicodestrings mode switch a string literal in an array of const stays vtAnsiString. }
program taocunicodeliteral2;

{$mode objfpc}{$H+}
{$modeswitch unicodestrings-}

function FirstKind(const A: array of const): Integer;
begin
  Result := A[0].VType;
end;

begin
  if FirstKind(['abc']) <> vtAnsiString then
    halt(1);
  writeln('ok');
end.
