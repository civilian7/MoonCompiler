program char_literal_widechar;

{ Delphi with unicode strings types a quoted character Char (WideChar), so StringOfChar('0', 3) is the
  UnicodeString overload. Unleashed mode keeps the literal an AnsiChar constant (a byte string plus #10
  stays a byte string) but picks the WideChar overload between character overloads; it took the
  AnsiString one (warning 4104 on the assignment, a conversion through the code page). }
{$mode unleashed}

begin
  var Text: string := StringOfChar('0', 3);
  var Line: UTF8String := UTF8String('a') + #10;
  var Separator := ',';
  Separator := Separator + ';';
  WriteLn(Text, ' ', Length(Line), ' ', Separator);
end.
