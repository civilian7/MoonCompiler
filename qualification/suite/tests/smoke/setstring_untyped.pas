program setstring_untyped;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$IFDEF FPC}{$mode unleashed}{$ENDIF}
{ SetString with an untyped pointer (Delphi rejects one): the characters have
  the size that the pointer is seen to point to; where nothing says it they are
  taken for AnsiChar, with warning 4146 at the lines marked so and at no other. }
type
  TChars = array of Char;
  TBytes = array of Byte;
var
  Failed: Boolean;
procedure Check(const AName, AGot, AWanted: string);
begin
  if AGot <> AWanted then
  begin
    WriteLn(AName, ': "', AGot, '" instead of "', AWanted, '"');
    Failed := True;
  end;
end;
var
  Source, S: string; W: WideString; A, Narrow: AnsiString; Chars: TChars; Bytes: TBytes; P: Pointer;
  Fixed: array[0..3] of Char; NarrowFixed: array[0..3] of AnsiChar; PW: PChar; PA: PAnsiChar;
begin
  Source := 'x' + #$AC00 + 'bcd';
  SetString(S, @Source[2], 3); Check('element', S, #$AC00 + 'bc');
  Narrow := 'narrow'; UniqueString(Narrow);
  P := @Narrow[2];
  SetString(S, P, 3);  // warned
  Check('pointer', S, 'arr');
  SetString(S, Pointer(Source), 5); Check('cast', S, Source);
  SetString(S, PChar(Source), 5); Check('typed', S, Source);
  SetString(W, @Source[1], 5); Check('wide', W, Source);
  SetLength(Chars, 2); Chars[0] := #$AC01; Chars[1] := 'z';
  SetString(S, @Chars[0], 2); Check('array', S, #$AC01 + 'z');
  Fixed[0] := 'p'; Fixed[1] := #$AC02; Fixed[2] := 'q'; Fixed[3] := 'r';
  SetString(S, @Fixed, 4); Check('fixed', S, 'p' + #$AC02 + 'qr');
  SetString(S, @Fixed[1], 2); Check('fixed element', S, #$AC02 + 'q');
  SetLength(Bytes, 2); Bytes[0] := Ord('h'); Bytes[1] := Ord('k');
  SetString(S, @Bytes[0], 2);  // warned
  Check('bytes', S, 'hk');
  SetString(S, PAnsiChar(@Bytes[0]), 2); Check('bytes typed', S, 'hk');
  SetString(A, @Bytes[0], 2); Check('bytes to ansi', string(A), 'hk');
  Source := 'xy';
  SetString(A, @Source[1], 2);  // warned
  Check('raw', string(A), 'x'#0);
  {$WARN SETSTRING_UNTYPED_POINTER OFF}
  SetString(S, P, 3);
  {$WARN SETSTRING_UNTYPED_POINTER ON}
  SetString(S, @Narrow[2], 3); Check('ansi element', S, 'arr');
  NarrowFixed[0] := 'a'; NarrowFixed[1] := 'b'; NarrowFixed[2] := 'c'; NarrowFixed[3] := 'd';
  SetString(S, @NarrowFixed, 4); Check('ansi fixed', S, 'abcd');
  SetString(S, @NarrowFixed[1], 2); Check('ansi fixed element', S, 'bc');
  SetString(S, Pointer(Narrow), 6); Check('ansi cast', S, 'narrow');
  SetString(S, PAnsiChar(Narrow), 6); Check('ansi typed', S, 'narrow');
  SetString(A, @Narrow[2], 3); Check('to ansi', string(A), 'arr');
  SetString(S, nil, 3); if Length(S) <> 3 then Check('nil', '', 'length 3');
  PW := @Source[1]; PA := @Narrow[1];
  SetString(S, PW + 1, 1); Check('typed sum', S, 'y');
  SetString(S, PA + 1, 2); Check('ansi sum', S, 'ar');
  if not Failed then
    WriteLn('SETSTRING_UNTYPED_OK');
end.
