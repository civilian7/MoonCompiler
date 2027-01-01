program tnullable8;

{ T? in the runtime library: lists, dictionaries, TValue; IsNullableType; New as a function; a nil Value raises
  EInvalidOpException }

{$mode unleashed}

uses
  SysUtils, TypInfo, Rtti, Generics.Collections, Generics.Defaults;

procedure Check(Ok: Boolean; Nr: Integer);
begin
  if not Ok then
  begin
    WriteLn('failed ', Nr);
    Halt(1);
  end;
end;

type
  TRow = record
    S: string;
    V: Integer?;
  end;
  PRow = ^TRow;
  TKind = (kA, kB, kC);

{ the bytes around the value are not zero }
function Rough<T>(const A: T?): T?;
begin
  FillChar(Result, SizeOf(Result), 255);
  if IsManagedType(T) then
    FillChar(Result, SizeOf(Result), 0);
  Result := A;
end;

procedure Same<T>(const A, B: T; Nr: Integer);
var
  X, Y, N: T?;
begin
  X := A;
  Y := Rough<T>(A);
  N := Rough<T>(nil);
  var C := TEqualityComparer<T?>.Default;
  var O := TComparer<T?>.Default;
  Check(C.Equals(X, Y) and (C.GetHashCode(X) = C.GetHashCode(Y)) and (O.Compare(X, Y) = 0), Nr);
  Check(C.Equals(N, nil) and (C.GetHashCode(N) = C.GetHashCode(nil)) and (O.Compare(N, nil) = 0), Nr + 1);
  Check(not C.Equals(X, N) and (O.Compare(N, X) < 0) and (O.Compare(X, N) > 0), Nr + 2);
  Y := B;
  Check(not C.Equals(X, Y) and (O.Compare(X, Y) < 0) and (O.Compare(Y, X) > 0), Nr + 3);
  var D := TDictionary<T?, Integer>.Create;
  D.Add(X, 1);
  D.Add(nil, 2);
  Check((D[Rough<T>(A)] = 1) and (D[N] = 2) and not D.ContainsKey(Y), Nr + 4);
  D.Free;
  var L := TList<T?>.Create;
  L.AddRange([Y, X, nil]);
  Check((L.IndexOf(Rough<T>(A)) = 1) and (L.IndexOf(N) = 2), Nr + 5);
  L.Sort;
  Check((L[0] = nil) and C.Equals(L[1], X) and C.Equals(L[2], Y), Nr + 6);
  L.Free;
end;

begin
  Same<Integer>(-3, 4, 10);
  Same<Byte>(3, 200, 20);
  Same<Int64>(-5000000000, 5, 30);
  Same<QWord>(5, High(QWord), 40);
  Same<Double>(-1.5, 2, 50);
  Same<Single>(1.5, 2, 60);
  Same<Currency>(1.5, 2, 70);
  Same<Boolean>(False, True, 80);
  Same<TKind>(kA, kC, 90);
  var S := 'ab';
  UniqueString(S);
  Same<string>(S, 'b', 100);
  Same<AnsiString>('ab', 'b', 110);
  Same<WideChar>('a', 'b', 120);
  Check(TEqualityComparer<string?>.Default.Equals(S, 'ab'), 130);
  Check(TEqualityComparer<Double?>.Default.Equals(0.0, -0.0), 131);

  Check(IsNullableType(Integer?) and not IsNullableType(Integer) and not IsNullableType(TRow), 140);
  var T: PTypeInfo;
  var O: SizeInt;
  Check(GetNullableInfo(TypeInfo(Integer?), T, O) and (T = TypeInfo(Integer)) and (O = 4), 141);
  Check(not GetNullableInfo(TypeInfo(TRow), T, O) and not GetNullableInfo(TypeInfo(Integer), T, O), 142);

  var V := TValue.From<Integer?>(5);
  Check(V.IsNullable and (V.NullableValue.AsInteger = 5) and (V.ToString = '5'), 150);
  V := TValue.From<Integer?>(nil);
  Check(V.IsNullable and V.NullableValue.IsEmpty and (V.ToString = '<Nil>'), 151);
  Check(TValue.MakeNullable(TypeInfo(string?), 'x').AsType<string?> = 'x', 152);
  Check(TValue.MakeNullable(TypeInfo(string?), TValue.Empty).AsType<string?> = nil, 153);
  Check(TValue.From<Integer>(3).NullableValue.AsInteger = 3, 154);

  var P: PRow;
  GetMem(P, SizeOf(TRow));
  FillChar(P^, SizeOf(TRow), 255);
  FreeMem(P);
  P := New(PRow);
  Check((P^.V = nil) and (P^.S = ''), 160);
  Dispose(P);

  var N: Integer? := nil;
  var Raised := False;
  try
    Check(N.Value = 0, 170);
  except
    on E: EInvalidOpException do
      Raised := E.Message <> '';
  end;
  Check(Raised, 171);
end.
