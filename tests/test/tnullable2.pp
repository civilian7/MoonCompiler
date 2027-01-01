program tnullable2;

{ T? over units, in generics, lists, closures, Variant, RTTI }

{$mode unleashed}

uses
  SysUtils, TypInfo, Variants, Generics.Collections, unullable1;

procedure Check(Ok: Boolean; Nr: Integer);
begin
  if not Ok then
  begin
    WriteLn('failed ', Nr);
    Halt(1);
  end;
end;

type
  TChild = class(TBase)
    function Next(const A: Integer?; out B: string?): Integer?; override;
  end;
  TCalc = reference to function(A: Integer?): Integer?;
  TAge = Integer?;
  TStep = class
  private
    FAge: Integer?;
  public
    class function Make(A: Integer): TStep;
    property Age: Integer? read FAge write FAge;
  end;
  TMoney = record
    V: Integer?;
    class function Parse(const S: string): TMoney?; static;
  end;
  PMoney = ^TMoney;
  TPacked = packed record
    B: Byte;
    V: Int64?;
  end;

function TChild.Next(const A: Integer?; out B: string?): Integer?;
begin
  Result := inherited Next(A, B);
  B := 'c';
end;

class function TStep.Make(A: Integer): TStep;
begin
  Result := TStep.Create;
  Result.Age := A;
end;

class function TMoney.Parse(const S: string): TMoney?;
var
  N: Integer;
  M: TMoney;
begin
  if TryStrToInt(S, N) then
  begin
    M.V := N;
    Result := M;
  end;
end;

procedure Add1(var A: Integer?);
begin
  A := A + 1;
end;

function Sum(const A: array of Integer?): Integer;
begin
  Result := 0;
  for var X in A do
    Result := Result + (X ?? 100);
end;

function Count(var N: Integer; V: Integer?): Integer?;
begin
  Inc(N);
  Result := V;
end;

function Flag(var N: Integer; V: Boolean?): Boolean?;
begin
  Inc(N);
  Result := V;
end;

procedure Untouched(out A: Integer?);
begin
end;

procedure Local;
type
  TLocal = record A, B: Integer; end;
var
  L: TLocal?;
  Items: array of TLocal?;
  T: TLocal;
  M: Integer?;
begin
  Check(L = nil, 40);
  T.A := 1; T.B := 8;
  L := T;
  SetLength(Items, 2);
  Items[1] := L;
  Check((Items[0] = nil) and (Items[1]?.B = 8), 41);
  var P: TProc := procedure begin M := (M ?? 0) + 1; end;
  P();
  P();
  Check(M = 2, 42);
  var F: TCalc := A => A * M;
  Check((F(3) = 6) and (F(nil) = nil), 43);
end;

begin
  var T: string?;
  var B: TBase := TChild.Create;
  Check((B.Next(4, T) = 5) and (T = 'c') and (B.Next(nil, T) = nil) and (B.Age = nil), 1);
  B.Free;
  var H := THold<string>.Create;
  Check((H.GetOr('no') = 'no') and (H.Get = nil), 2);
  H.Put('yes');
  Check((H.GetOr('no') = 'yes') and H.Same('yes') and not H.Same(nil), 3);
  H.Free;
  Check((Opt<Integer>(3, True) = 3) and (Opt<Integer>(3, False) = nil), 4);
  Check((Twice(4) = 8) and (Twice(nil) = nil) and (Start = 2.5), 5);
  var L := TList<Integer?>.Create;
  L.Add(3);
  L.Add(nil);
  Check((L[0] = 3) and (L[1] = nil) and (L.Count = 2), 6);
  Check(Pos('?>', string(L.ClassName)) > 0, 7);
  L.Free;
  var D := TDictionary<string, Integer?>.Create;
  D.Add('a', nil);
  D.Add('b', 5);
  Check((D['a'] = nil) and (D['b'] = 5), 8);
  D.Free;
  Check((TypeInfo(Integer?) = TypeInfo(TAge)) and
    (Pos('?', string(PTypeInfo(TypeInfo(string?))^.Name)) > 0), 9);
  var A: TArray<Integer?> := [1, nil, 3];
  SetLength(A, 5);
  Check((A[1] = nil) and (A[2] = 3) and (A[4] = nil) and (Sum(A) = 304) and (Sum([1, nil]) = 101), 10);
  Add1(A[0]);
  Check(A[0] = 2, 11);
  { each side is evaluated once }
  var N := 0;
  Check((Count(N, 2) + Count(N, 3) = 5) and (N = 2), 12);
  Check((Count(N, nil) ?? Count(N, 5) = 5) and (N = 4), 13);
  Check((Count(N, 4) ?? Count(N, 5) = 4) and (N = 5), 14);
  { also where the first is nil }
  N := 0;
  Check((Count(N, nil) + Count(N, 3) = nil) and (N = 2), 30);
  Check(((Count(N, nil) > 1) = False) and (N = 3), 31);
  N := 0;
  Check(((Flag(N, nil) and Flag(N, False)) = False) and (N = 2), 32);
  Check(((Flag(N, nil) or Flag(N, True)) = True) and (N = 4), 33);
  Check(((Flag(N, nil) and Flag(N, True)) = nil) and (N = 6), 34);
  { an out parameter starts as nil }
  A[0] := 5;
  Untouched(A[0]);
  Check(A[0] = nil, 35);
  A[0] := 2;
  { Null and Unassigned are nil }
  var V: Variant := A[1];
  Check(VarIsNull(V), 15);
  A[0] := V;
  Check(A[0] = nil, 16);
  V := 12;
  A[0] := V;
  V := A[0];
  Check((A[0] = 12) and (V = 12), 17);
  V := Unassigned;
  A[0] := V;
  Check(A[0] = nil, 18);
  T := 'text';
  V := T;
  Check(V = 'text', 19);
  { properties }
  var S := TStep.Make(3);
  S.Age ??= 9;
  Check(S.Age = 3, 20);
  S.Age := nil;
  S.Age ??= 9;
  Check((S.Age = 9) and (S.Age?.ToString ?? '-' = '9'), 21);
  S.Free;
  Check((TMoney.Parse('44').Value.V = 44) and (TMoney.Parse('z') = nil), 22);
  var P: PMoney;
  GetMem(P, SizeOf(TMoney));
  FillChar(P^, SizeOf(TMoney), 255);
  FreeMem(P);
  New(P);
  Check(P^.V = nil, 23);
  Dispose(P);
  Check((SizeOf(TPacked) = 17) and (SizeOf(Int64?) = 16) and (SizeOf(Byte?) = 2), 24);
  Local;
  var Raised := False;
  try
    N := A[1].Value;
  except
    on E: Exception do
      Raised := True;
  end;
  Check(Raised, 25);
  Raised := False;
  try
    N := A[1] ?? raise EArgumentException.Create('none');
  except
    on E: EArgumentException do
      Raised := True;
  end;
  Check(Raised, 26);
end.
