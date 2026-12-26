program if_expression_set;
{ An if expression whose values are bracket lists is a set where a set is asked
  for. It was always a dynamic array, so that `S := if B then [x] else []` did
  not compile. All values up to the last block are those of Delphi 13 Win64. }
{$mode unleashed}
uses SysUtils;
type
  TE = (e0, e1, e2, e3);
  TES = set of TE;
  TBS = set of Byte;
  TRec = record F: TES; end;
var
  B: Boolean = True;
  X: Integer = 2;
  E: TE = e3;
  S: TES = [e1];

procedure W(const A: TES);
begin
  for var I in A do Write(' ', Ord(I));
  WriteLn(';');
end;

procedure O(const A: TES); overload; begin Write('set'); W(A); end;
procedure O(const A: string); overload; begin WriteLn('str ', A); end;

function R(A: Integer): TES;
begin
  Exit(if A = 0 then [e1, e3] else if A = 1 then [] else [e0..e2]);
end;

{ the untyped form is copied into another routine }
function Pick(A: Integer): TES; inline;
begin
  Result := if A > 1 then [e2, E] else [e0];
end;

{ the depth of an else chain must not multiply the forms kept }
function Chain(A: Integer): TES;
begin
  Result := if A = 0 then [e0] else if A = 1 then [e1] else if A = 2 then [e2] else if A = 3 then [e3]
    else if A = 4 then [e0] else if A = 5 then [e1] else if A = 6 then [e2] else if A = 7 then [e3]
    else if A = 8 then [e0] else if A = 9 then [e1] else if A = 10 then [e2] else if A = 11 then [e3]
    else if A = 12 then [e0] else if A = 13 then [e1] else if A = 14 then [e2] else if A = 15 then [e3]
    else if A = 16 then [e0] else if A = 17 then [e1] else if A = 18 then [e2] else if A = 19 then [e3]
    else if A = 20 then [e0] else if A = 21 then [e1] else if A = 22 then [e2] else if A = 23 then [e3]
    else if A = 24 then [e0] else if A = 25 then [e1] else if A = 26 then [e2] else if A = 27 then [e3]
    else if A = 28 then [e0] else if A = 29 then [e1] else if A = 30 then [e2] else [E, e1];
end;

type
  TBox<T> = class
    class function Get(A: Boolean): TES; static;
  end;

class function TBox<T>.Get(A: Boolean): TES;
begin
  Result := if A then [e0] else [e1, e2];
end;

var
  Rec: TRec;
  Bytes: TBS;
  F: TFunc<TES>;
  Numbers: TArray<Integer>;
begin
  var D: TES := if B then [e1] else [];
  W(D);
  D := if B then [] else [e1];
  W(D);
  D := if not B then [e1] else [e2, E];
  W(D);
  D := (if X = 1 then [e0] else if X = 2 then (if B then [e2, E] else [e1]) else S);
  W(D);
  W(if B then [e1] else [e2]);
  W(if B then S else [e2]);
  W(if not B then S else [e2]);
  W(if B then [e2] else S);
  O(if B then [e1] else [e2]);
  W(S + (if B then [e3] else []));
  W((if B then [e3] else []) + S - (if B then [e1] else []));
  WriteLn(e1 in (if B then [e1] else []), ' ', X in (if B then [1, 3] else [2]), ' ', S = (if B then [e1] else []));
  Rec.F := if B then [e1] else [e2];
  W(Rec.F);
  Bytes := if B then [1, X] else [3..5];
  for var I in Bytes do Write(' ', I);
  WriteLn;
  W(R(0)); W(R(1)); W(R(2));
  W(Pick(1)); W(Pick(2));
  W(Chain(14)); W(Chain(31));
  W(TBox<Integer>.Get(True)); W(TBox<Integer>.Get(False));
  F := function: TES
    begin
      Result := if X > 5 then [e1] else [E];
    end;
  W(F());
  { not in Delphi: the same with case, and an array where a set is not asked
    for }
  D := case X of 1: [e1]; 2: [e2, e3]; else [];
  W(D);
  Numbers := if B then [1, 700] else [];
  WriteLn(Length(Numbers), ' ', Numbers[1]);
  var Inferred := if not B then [] else [X, 700];
  WriteLn(Length(Inferred), ' ', Inferred[0]);
end.
