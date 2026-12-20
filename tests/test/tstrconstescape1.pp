{ In a UTF-8 source a #-escape below 256 is that code point (#$E9 = U+00E9), also when a later part of the
  same string constant is wide (#$100, a surrogate pair, a quoted non-ASCII character): it turned into
  U+FFFD when the constant switched to wide after it. }
program tstrconstescape1;

{$mode delphiunicode}
{$codepage utf8}

procedure Expect(const S: UnicodeString; const Codes: array of Word; Code: Integer);
var
  I: Integer;
begin
  if Length(S) <> Length(Codes) then
    halt(Code);
  for I := 0 to High(Codes) do
    if Ord(S[I + 1]) <> Codes[I] then
      halt(Code);
end;

begin
  Expect('u'#$E9, [$75, $E9], 1);
  Expect('u'#$E9#$100, [$75, $E9, $100], 2);
  Expect(#$E9#$100, [$E9, $100], 3);
  Expect(#$80#$FF#$1F600, [$80, $FF, $D83D, $DE00], 4);
  Expect('a'#$E9'é', [$61, $E9, $E9], 5);
  Expect('x'#$100#$E9, [$78, $100, $E9], 6);
  Expect('é'#$E9, [$E9, $E9], 7);
  writeln('ok');
end.
