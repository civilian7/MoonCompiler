{ yield together with the other statements }
{$mode unleashed}
program tyield2;
uses ucapture, SysUtils, Classes, Generics.Collections;

type
  TRec = record
    A: Integer;
    S: string;
  end;
  TShape = class
    Name: string;
  end;
  TCircle = class(TShape)
    R: Integer;
  end;
  TStore = class
  private
    FFactor: Integer;
    FRecs: array of TRec;
  public
    function Names(const Prefix: string): IEnumerable<string>;
    function Mapped: IEnumerable<Integer>;
    class function Evens(Max: Integer): IEnumerable<Integer>; static;
  end;
  TSeq = class
    class function Map<T, R>(Source: IEnumerable<T>; F: TFunc<T, R>): IEnumerable<R>; static;
    class function Zip<A, B>(X: IEnumerable<A>; Y: IEnumerable<B>): IEnumerable<TPair<A, B>>; static;
    class function Take<T>(Source: IEnumerable<T>; N: Integer): IEnumerable<T>; static;
  end;

function TStore.Names(const Prefix: string): IEnumerable<string>;
begin
  for var I := 0 to High(FRecs) do
    with FRecs[I] do
    begin
      yield Prefix + S;
      A := A + 1;
      yield S + IntToStr(A);
    end;
end;

function TStore.Mapped: IEnumerable<Integer>;
begin
  var F: TFunc<Integer, Integer> := X => X * FFactor;
  for var R in FRecs do
    yield F(R.A);
end;

class function TStore.Evens(Max: Integer): IEnumerable<Integer>;
begin
  for var I := 0 to Max step 2 do
  begin
    if I = 4 then Continue;
    yield I;
  end;
end;

class function TSeq.Map<T, R>(Source: IEnumerable<T>; F: TFunc<T, R>): IEnumerable<R>;
begin
  for var X in Source do
    yield F(X);
end;

class function TSeq.Zip<A, B>(X: IEnumerable<A>; Y: IEnumerable<B>): IEnumerable<TPair<A, B>>;
begin
  var E := Y.GetEnumerator;
  for var V in X do
    if E.MoveNext then
      yield TPair<A, B>.Create(V, E.Current)
    else
      Exit;
end;

class function TSeq.Take<T>(Source: IEnumerable<T>; N: Integer): IEnumerable<T>;
begin
  if N <= 0 then Exit;
  for var X in Source do
  begin
    yield X;
    Dec(N);
    if N = 0 then Break;
  end;
end;

function Recs: IEnumerable<TRec>;
type
  TLocal = record X: string; end;
var
  L: TLocal;
  R: TRec;
  Arr: array[0..2] of string;
begin
  L.X := 'loc';
  R.A := 1; R.S := L.X;
  Arr[1] := 'arr';
  yield R;
  R.S := Arr[1] + L.X; Inc(R.A);
  yield R;
end;

function Shapes(List: TObjectList<TShape>): IEnumerable<string>;
begin
  for var S in List do
    match S of
      TCircle (R: > 5) var C: yield C.Name + '>5 ' + C.R.ToString;
      TCircle var C: begin yield C.Name; yield 'small'; end;
      _: yield 'shape ' + S.Name;
    end;
end;

function Deep: IEnumerable<Integer>;
begin
  try
    try
      for var I := 1 to 3 do
      begin
        defer Write('d', I, ' ');
        if I = 2 then Continue;
        yield I;
      end;
    finally
      Write('f1 ');
      raise Exception.Create('in finally');
    end;
  finally
    Write('f2 ');
  end;
end;

function Catching(const S: string): IEnumerable<Integer>;
begin
  for var P in S.Split([',']) do
  begin
    var V := 0;
    try
      V := StrToInt(P);
    except
      on E: EConvertError do V := -1;
    end;
    yield V;
  end;
end;

function Owned: IEnumerable<Integer>;
begin
  var L := autofree TStringList.Create;
  L.Add('1'); L.Add('22');
  for var S in L do yield S.Length;
end;

function Mods(N: Integer; S: string): IEnumerable<string>;
begin
  while N > 0 do
  begin
    S := S + '!';
    yield S;
    N -= 1;
  end;
end;

function Nothing: IEnumerable<Integer>;
begin
  if False then yield 1;
end;

function Bytes(A, B: Byte): IEnumerable<Byte>;
begin
  for var I: Byte := A to B do yield I;
end;

function ListOf: IEnumerable<TArray<Integer>>;
begin
  yield [1, 2];
  yield [];
  yield [3, 4, 5];
end;

begin
  StartCapture;
  var St := TStore.Create;
  St.FFactor := 3;
  SetLength(St.FRecs, 2);
  St.FRecs[0].A := 1; St.FRecs[0].S := 'x';
  St.FRecs[1].A := 5; St.FRecs[1].S := 'y';
  for var S in St.Names('p-') do Write(S, ' ');
  for var V in St.Mapped do Write(V, ' ');
  for var V in TStore.Evens(8) do Write(V, ' ');
  WriteLn;
  St.Free;
  for var S in TSeq.Map<Integer, string>(TStore.Evens(6), X => 'n' + X.ToString) do Write(S, ' ');
  for var Z in TSeq.Zip<Integer, string>(TStore.Evens(100), Mods(3, 'a')) do Write(Z.Key, Z.Value, ' ');
  for var V in TSeq.Take<Integer>(TStore.Evens(MaxInt - 5), 3) do Write(V, ' ');
  WriteLn;
  for var R in Recs do Write(R.A, R.S, ' ');
  WriteLn;
  var L := TObjectList<TShape>.Create;
  var C := TCircle.Create; C.Name := 'c1'; C.R := 9; L.Add(C);
  C := TCircle.Create; C.Name := 'c2'; C.R := 2; L.Add(C);
  var Sh := TShape.Create; Sh.Name := 's'; L.Add(Sh);
  for var S in Shapes(L) do Write(S, '; ');
  WriteLn;
  L.Free;
  try
    for var V in Deep do Write('[', V, '] ');
  except
    on E: Exception do WriteLn(E.Message);
  end;
  for var V in Catching('1,zz,3') do Write(V, ' ');
  for var V in Owned do Write(V, ' ');
  WriteLn;
  var M := Mods(2, 'q');
  for var S in M do Write(S, ' ');
  for var S in M do for var T in M do Write(S, T, ' ');
  for var V in Nothing do Write(V);
  for var V in Bytes(253, 255) do Write(V, ' ');
  for var A in ListOf do Write(Length(A), ' ');
  WriteLn;
  CheckCapture(
    'p-x x2 p-y y6 6 18 0 2 6 8 '#10 +
    'n0 n2 n6 0a! 2a!! 6a!!! 0 2 6 '#10 +
    '1loc 2arrloc '#10 +
    'c1>5 9; c2; small; shape s; '#10 +
    '[1] d1 d2 [3] d3 f1 f2 in finally'#10 +
    '1 -1 3 1 2 '#10 +
    'q! q!! q!q! q!q!! q!!q! q!!q!! 253 254 255 2 0 3 '#10);
end.
