program tternary1;

{ %OPT=-Sew }

{ A ? B : C: precedence, nesting, types, and where a colon or a question mark means something else }

{$mode unleashed}

uses
  SysUtils, Generics.Collections, Generics.Defaults;

procedure Check(Ok: Boolean; Nr: Integer);
begin
  if not Ok then
  begin
    WriteLn('failed ', Nr);
    Halt(1);
  end;
end;

const
  Wide = SizeOf(Pointer) = 8 ? 'wide' : 'small';
  Two = 3 > 4 ? 1 : 2;

type
  TA = class
    V: Integer;
  end;
  TB = class(TA)
  end;
  TE = (eA, eB);

var
  Calls: Integer;

function Count(N: Integer): Integer;
begin
  Inc(Calls);
  Result := N;
end;

function Kind(const S: string): string; overload;
begin
  Result := 's';
end;

function Kind(I: Integer): string; overload;
begin
  Result := 'i';
end;

function Pick<T>(B: Boolean; const X, Y: T): T;
begin
  Result := B ? X : Y;
end;

function Same(X: Integer): Integer;
begin
  Result := X;
end;

function Twice(X: Integer): Integer;
begin
  Result := X * 2;
end;

function Say(F: TFunc<Integer, string>): string;
begin
  Result := F(1) + F(5);
end;

procedure Test;
var
  Text: string;
begin
  var A := 5;
  Check((Wide = (SizeOf(Pointer) = 8 ? 'wide' : 'small')) and (Two = 2), 1);
  Check((A > 3 ? 1 : 2) = 1, 2);
  Check((A = 3 ? 'three' : A = 5 ? 'five' : 'other') = 'five', 3);
  Check((A = 5 ? A > 9 ? 1 : 2 : 3) = 2, 4);
  { only one is evaluated }
  Check((A > 3 ? Count(7) : Count(8)) = 7, 5);
  Check(Calls = 1, 6);
  Check((Kind(A > 3 ? 1 : 2) = 'i') and (Kind(A > 3 ? 'x' : 'yy') = 's'), 7);
  { the type after IS and AS is not the one of a nullable }
  var O: TA := TB.Create;
  O.V := 4;
  Check((O is TB ? 1 : 2) = 1, 8);
  Check((O is TObject ? O.V : 2) = 4, 9);
  Check((A = Integer(5) ? 1 : 2) = 1, 10);
  { beside the other question marks }
  var M: Integer? := A > 3 ? nil : A;
  Check((M = nil ? 1 : M.Value) = 1, 11);
  Check((M ?? 3 > 2 ? 1 : 2) = 1, 12);
  Check((O?.V > 3 ? 1 : 2) = 1, 13);
  var L: TArray<Integer> := [1, 2];
  Check((L?[0] = 1 ? 1 : 2) = 1, 14);
  Check((SizeOf(Integer?) = 8 ? 1 : 2) = 1, 15);
  { beside the other colons }
  Str(A > 3 ? A : 0:4, Text);
  Check(Text = '   5', 16);
  var Found := 0;
  match A of
    5: Found := A > 1 ? 1 : 2;
  else
    Found := 3;
  end;
  Check(Found = 1, 17);
  case A > 3 ? eB : eA of
    eA: Found := 4;
    eB: Found := A > 3 ? 5 : 6;
  end;
  Check(Found = 5, 18);
  Check($'{A > 3 ? 'in' : 'out'} {A > 3 ? 1 : 2:3}|' = 'in   1|', 19);
  { types }
  L := A > 3 ? [1, 2, 3] : [4];
  Check(Length(L) = 3, 20);
  var D := A < 3 ? 1 : 2.5;
  Check(D = 2.5, 21);
  Text := A > 3 ? 'a' : 'b';
  Check(Text = 'a', 22);
  Check((Pick<string>(True, 'p', 'q') = 'p') and (Pick<Integer>(False, 1, 2) = 2), 23);
  { statements }
  A += A > 3 ? 1 : 2;
  Check(A = 6, 24);
  while A > 3 ? True : False do
    Dec(A);
  Check(A = 3, 25);
  if A = 3 ? True : False then
    Found := 9;
  Check(Found = 9, 26);
  Found := 0;
  for var I in A = 3 ? [7, 8] : [9] do
    Found += I;
  Check(Found = 15, 27);
  { lambdas }
  var F: TFunc<Integer, Integer> := X => X > 2 ? X : -X;
  Check((F(1) = -1) and (F(3) = 3), 28);
  F := A = 3 ? @Twice : @Same;
  Check(F(4) = 8, 29);
  Check(Say(X => X > 2 ? 'big' : 'small') = 'smallbig', 30);
  Check(Say(X =>
    begin
      var Q: Integer? := X;
      var R := Q = 1 ? case X of 1: 'one'; else 'x' : 'many';
      var T: string := R;
      Result := T;
    end) = 'onemany', 31);
  Check(Say(X => $'{X > 2 ? 1 : 2:2}') = ' 2 1', 32);
  O.Free;
end;

procedure TestComparers;
begin
  { overloads that take a method, a routine and a method reference: the last }
  var L := TList<Integer>.Create;
  L.AddRange([3, 1, 2]);
  L.Sort(TComparer<Integer>.Construct((A, B) => B - A));
  Check((L[0] = 3) and (L[2] = 1), 40);
  var Sign := 1;
  L.Sort(TComparer<Integer>.Construct((A, B) => (A - B) * Sign));
  Check((L[0] = 1) and (L[2] = 3), 41);
  L.Free;
end;

begin
  Test;
  TestComparers;
end.
