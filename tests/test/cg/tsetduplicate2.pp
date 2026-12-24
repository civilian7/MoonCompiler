{ %FAIL }
program tsetduplicate2;

{ outside the Delphi modes it stays an error }

{$mode objfpc}

var
  Key: Char;
begin
  Key := '5';
  if Key in ['0'..'9', '5'] then
    WriteLn('ok');
end.
