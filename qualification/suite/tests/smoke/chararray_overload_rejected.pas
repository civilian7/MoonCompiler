program chararray_overload_rejected;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$mode delphiunicode}
{ Two arrays of characters that each prefer another candidate: undecided, as in Delphi. }

function Pick(const A: string; B: PWideChar): Integer; overload; begin Result := 1; end;
function Pick(A: PWideChar; const B: string): Integer; overload; begin Result := 2; end;

var
  Text: array[0..9] of Char;
begin
  Text := 'abc';
  Writeln(Pick(Text, Text));
end.
