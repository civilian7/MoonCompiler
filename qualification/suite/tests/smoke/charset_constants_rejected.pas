program charset_constants_rejected;
{$mode unleashed}{$codepage utf8}
{ A character above #255 is no element of a set, which has at most 256.  Each
  form below is an error of its own; none may put "?" or the low byte into the
  set instead.  The test expects exactly nine errors. }
uses
  SysUtils;

type
  W = WideChar;

const
  Later = #$0410;
  Alone = [W('가')];
  AfterByteChar = ['a', '가'];
  InRange = [W('a')..W('가')];
  ByName = ['a', Later];
  Typed: TSysCharSet = ['a', #$0100];

var
  C: WideChar;
  Chars: TSysCharSet;
begin
  C := '가';
  Chars := ['a', '가'];
  if CharInSet(C, Chars) then
    WriteLn('charinset');
  if C in ['a'..'가'] then
    WriteLn('in');
  Include(Chars, '가');
  Exclude(Chars, Later);
end.
