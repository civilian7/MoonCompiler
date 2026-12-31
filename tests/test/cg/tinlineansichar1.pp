{ %OPT=-Munleashed }
program tinlineansichar1;

{ var X := <AnsiChar value>: an AnsiChar, as in Delphi. A character literal and
  an expression that chooses between literals are text. }

uses
  TypInfo;

type
  TLetter = 'a'..'f';

const
  Plain = 'a';
  Typed: AnsiChar = 'b';

function Letter: AnsiChar;
begin
  Result := 'q';
end;

procedure Check(ANumber: Integer; AGot, AExpected: PTypeInfo);
begin
  if AGot^.Name <> AExpected^.Name then
    begin
      WriteLn(ANumber, ': ', AGot^.Name, ' in place of ', AExpected^.Name);
      Halt(ANumber);
    end;
end;

var
  S: AnsiString;
  A: AnsiChar;
  P: PAnsiChar;
  W: WideChar;
  R: record C: AnsiChar; end;
  L: array[0..1] of AnsiChar;
  B: Boolean;
begin
  S := 'xyz';
  A := 'k';
  P := 'pq';
  W := 'w';
  R.C := 'r';
  L[0] := 'l';
  B := ParamCount = 0;

  var V1 := A;
  Check(1, TypeInfo(V1), TypeInfo(AnsiChar));
  var V2 := Letter();
  Check(2, TypeInfo(V2), TypeInfo(AnsiChar));
  var V3 := S[1];
  Check(3, TypeInfo(V3), TypeInfo(AnsiChar));
  var V4 := P^;
  Check(4, TypeInfo(V4), TypeInfo(AnsiChar));
  var V5 := R.C;
  Check(5, TypeInfo(V5), TypeInfo(AnsiChar));
  var V6 := L[0];
  Check(6, TypeInfo(V6), TypeInfo(AnsiChar));
  var V7 := AnsiChar(66);
  Check(7, TypeInfo(V7), TypeInfo(AnsiChar));
  var V8 := Typed;
  Check(8, TypeInfo(V8), TypeInfo(AnsiChar));
  var V9 := Succ(A);
  Check(9, TypeInfo(V9), TypeInfo(AnsiChar));
  var V10 := if B then A else 'b';
  Check(10, TypeInfo(V10), TypeInfo(AnsiChar));
  var V11 := W;
  Check(11, TypeInfo(V11), TypeInfo(WideChar));

  var T := '';
  var V12 := 'a';
  Check(12, TypeInfo(V12), TypeInfo(T));
  var V13 := Plain;
  Check(13, TypeInfo(V13), TypeInfo(T));
  var V14 := if B then 'a' else 'b';
  Check(14, TypeInfo(V14), TypeInfo(T));
  var V15 := case ParamCount of 0: 'a'; else 'b';
  Check(15, TypeInfo(V15), TypeInfo(T));
  var V16 := if B then (if B then 'a' else 'c') else 'b';
  Check(16, TypeInfo(V16), TypeInfo(T));
  var V17 := if B then 'a' else 'bc';
  Check(17, TypeInfo(V17), TypeInfo(T));

  if (V1 <> 'k') or (V3 <> 'x') or (V10 <> 'k') or (V14 <> 'a') or (V16 <> 'a') then
    Halt(20);
  WriteLn('ok');
end.
