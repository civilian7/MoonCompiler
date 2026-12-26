program generic_self_type;

{ A generic type that names itself for another type in its own declaration, and
  generic types that name each other. The expected lines are those of Delphi 13
  Win64, whose class names are not compared. }
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

type
  TGen<T> = class
    Other: TGen<Byte>;
    V: T;
  end;

  TWide<T> = class
  type
    TNest = class
      N: TWide<Word>;
      W: T;
    end;
  public
    F: TWide<Byte>;
    V: T;
    Nest: TNest;
    Far: TWide<string>.TNest;
    function M(X: TWide<string>): TWide<Char>;
    property P: TWide<Byte> read F;
  end;

  TPair<K, V> = class
    Swap: TPair<V, K>;
    Key: K;
    Prev: TPair<string, string>;
  end;

  TRec<T> = record
    P: ^TRec<Byte>;
    V: T;
    class function Make: TRec<Byte>; static;
  end;

  IGen<T> = interface
    function Get: IGen<Byte>;
  end;

  TImpl = class(TInterfacedObject, IGen<Byte>)
    function Get: IGen<Byte>;
  end;

  TRight<T> = class;

  TLeft<T> = class
    R: TRight<T>;
    B: TRight<Byte>;
    V: T;
    function Next(X: TRight<Byte>): TRight<string>;
  end;

  TRight<T> = class
    L: TLeft<T>;
    W: TLeft<Word>;
    V: T;
    function Back: TLeft<Char>;
  end;

  TOne<T> = class;
  TTwo<T> = class;

  { the types that these three name form a net with many ways through it }
  TThree<T> = class
    A: TOne<Byte>;
    B: TTwo<T>;
    C: TThree<TArray<Byte>>;
    V: T;
    function Next: TOne<T>;
  end;

  TOne<T> = class
    B: TTwo<Byte>;
    C: TThree<T>;
    D: TThree<Char>;
    V: T;
    function Next: TTwo<Char>;
  end;

  TTwo<T> = class
    A: TOne<Byte>;
    C: TThree<Byte>;
    D: TOne<T>;
    V: T;
    function Next: TThree<string>;
  end;

function TWide<T>.M(X: TWide<string>): TWide<Char>;
begin
  Result := TWide<Char>.Create;
  Result.V := X.V[1];
  Result.F := TWide<Byte>.Create;
  Result.F.V := 9;
end;

class function TRec<T>.Make: TRec<Byte>;
begin
  Result.V := 77;
  Result.P := nil;
end;

function TImpl.Get: IGen<Byte>;
begin
  Result := Self;
end;

function TLeft<T>.Next(X: TRight<Byte>): TRight<string>;
begin
  Result := TRight<string>.Create;
  Result.V := Chr(X.V) + 'n';
end;

function TRight<T>.Back: TLeft<Char>;
begin
  Result := TLeft<Char>.Create;
  Result.V := 'b';
end;

function TThree<T>.Next: TOne<T>;
begin
  Result := TOne<T>.Create;
  Result.V := V;
end;

function TOne<T>.Next: TTwo<Char>;
begin
  Result := TTwo<Char>.Create;
  Result.V := 'x';
end;

function TTwo<T>.Next: TThree<string>;
begin
  Result := TThree<string>.Create;
  Result.V := 's';
end;

var
  N: TThree<Integer>;
  G: TGen<Integer>;
  W: TWide<Integer>;
  S: TWide<string>;
  P: TPair<Integer, string>;
  L: TLeft<Integer>;
  R: TRight<Byte>;
  I: IGen<Byte>;
begin
  G := TGen<Integer>.Create;
  G.V := 70000;
  G.Other := TGen<Byte>.Create;
  G.Other.V := 200;
  G.Other.Other := G.Other;
  Writeln(G.V, ' ', G.Other.Other.V, ' ', SizeOf(G.Other.V));

  W := TWide<Integer>.Create;
  S := TWide<string>.Create;
  S.V := 'zq';
  W.Nest := TWide<Integer>.TNest.Create;
  W.Nest.W := -5;
  W.Nest.N := TWide<Word>.Create;
  W.Nest.N.V := 65535;
  W.Far := TWide<string>.TNest.Create;
  W.Far.W := 'far';
  Writeln(W.M(S).V, W.M(S).P.V, ' ', W.Nest.N.V, ' ', W.Nest.W, ' ', W.Far.W);

  P := TPair<Integer, string>.Create;
  P.Key := 5;
  P.Swap := TPair<string, Integer>.Create;
  P.Swap.Key := 'k';
  P.Swap.Swap := P;
  Writeln(P.Swap.Swap.Key, P.Swap.Key);

  I := TImpl.Create;
  Writeln(TRec<Integer>.Make.V, ' ', SizeOf(TRec<Int64>), ' ', I.Get.Get <> nil);

  L := TLeft<Integer>.Create;
  R := TRight<Byte>.Create;
  R.V := 65;
  R.W := TLeft<Word>.Create;
  R.W.V := 65534;
  L.B := R;
  Writeln(L.Next(R).V, ' ', L.Next(R).Back.V, ' ', L.B.W.V, ' ', SizeOf(R.V));

  N := TThree<Integer>.Create;
  N.V := 12;
  Writeln(N.Next.V, N.Next.Next.V, N.Next.Next.Next.V, N.Next.Next.Next.Next.V);
end.
