program chr_widechar;

{ Delphi with unicode strings: Chr gives a Char (WideChar), so a Word code
  point stays whole and Char's helper applies to it. }
{$mode unleashed}

uses
  SysUtils, Character;

begin
  var Key: Word := $AC00;
  WriteLn(SizeOf(Chr(Key)), ' ', Chr(Key) = #$AC00, ' ', Chr(65).IsLetter);
end.
