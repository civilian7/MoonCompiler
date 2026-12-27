program suspicious_typecast;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$IFDEF FPC}{$mode unleashed}{$ENDIF}
{ A string variable cast to a pointer to characters of the other size: warning
  4143 at the lines marked so, as Delphi's W1044, and at no other. }
type TMy = type string; TMyA = type AnsiString;
const C = 'abc'; CU: string = 'x';
var
  U: string; A: AnsiString; R: RawByteString; U8: UTF8String; W: WideString;
  PA: PAnsiChar; PW: PWideChar; PB: PByte; P: Pointer; I: NativeInt; M: TMy; MA: TMyA; PC: PChar;
  AW: array[0..3] of WideChar; AA: array[0..3] of AnsiChar;
begin
  PA := PAnsiChar(U);  // warned
  PA := PAnsiChar(W);  // warned
  PA := PAnsiChar(M);  // warned
  PA := PAnsiChar(A + '.x');  // warned
  PA := PAnsiChar(U + 'x');  // warned
  PA := PAnsiChar(CU);  // warned
  PW := PWideChar(A);  // warned
  PW := PWideChar(R);  // warned
  PW := PWideChar(U8);  // warned
  PW := PWideChar(MA);  // warned
  PC := PChar(A);  // warned
  PA := PAnsiChar(PW);
  PW := PWideChar(PA);
  PA := PAnsiChar(@U[1]);
  PA := PAnsiChar(PChar(U));
  PA := PAnsiChar(@AW);
  PA := PAnsiChar(AnsiString(U));
  PA := PAnsiChar(UTF8String(U));
  PA := PAnsiChar(C);
  PA := PAnsiChar('abc');
  PW := PWideChar('abc');
  PA := PAnsiChar(Pointer(U));
  PW := PWideChar(Pointer(A));
  PA := PAnsiChar(PB);
  PB := PByte(U); PB := PByte(A);
  P := Pointer(U);
  PW := PWideChar(U); PA := PAnsiChar(A); PA := PAnsiChar(R); PA := PAnsiChar(U8); PW := PWideChar(W); PW := PWideChar(string(A));
  I := NativeInt(U); PA := PAnsiChar(I);
  PW := PWideChar(PByte(PA));
  PA := PAnsiChar('');
  PA := PAnsiChar(AnsiString(A + '.x'));
  PA := PAnsiChar(@AA); PW := @AW;
  U := string(PAnsiChar(A));
  {$WARN SUSPICIOUS_TYPECAST OFF}
  PA := PAnsiChar(U);
  {$WARN SUSPICIOUS_TYPECAST ON}
end.
