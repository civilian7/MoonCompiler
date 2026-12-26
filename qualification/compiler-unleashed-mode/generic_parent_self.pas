program generic_parent_self;

{ A class as a type argument of its own parent. It was a syntax error, in a
  generic followed by an access violation of the compiler. }
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

uses
  Generics.Collections, generic_parent_self_base;

type
  TItem<T> = class(TLinked<TItem<T>>)
    N: TItem<Byte>;
    W: T;
  end;

  { of another type than itself }
  TOther<T> = class(TLinked<TOther<Byte>>)
    W: T;
  end;

  { two parents up, and as a parameter of its own }
  TMid<T; U: class> = class(TLinked<U>)
    M: T;
  end;

  TFar<T> = class(TMid<T, TFar<T>>)
    W: T;
  end;

  TFarther<T> = class(TFar<TFarther<T>>)
    Z: T;
  end;

  { each a type argument of the parent of the other }
  TRight<T> = class;

  TLeft<T> = class(TLinked<TRight<T>>)
    W: T;
  end;

  TRight<T> = class(TLinked<TLeft<T>>)
    Z: T;
  end;

  TTree<T> = class(TObjectList<TTree<T>>)
    W: T;
  end;

  TNamed<T> = class(TDictionary<T, TNamed<T>>)
    W: T;
  end;

  ISame<T> = interface
    function Same(A: T): Boolean;
  end;

  TNode<T> = class(TInterfacedObject, ISame<TNode<T>>)
    V: T;
    function Same(A: TNode<T>): Boolean;
  end;

function TNode<T>.Same(A: TNode<T>): Boolean;
begin
  Result := A = Self;
end;

var
  A: TItem<Integer>;
  O: TOther<string>;
  F: TFar<Integer>;
  G: TFarther<Char>;
  L: TLeft<Integer>;
  U: TUnitItem<string>;
  P: TPlainItem;
  T: TTree<Integer>;
  D: TNamed<string>;
  N: TNode<Integer>;
  S: ISame<TNode<Integer>>;
begin
  A := TItem<Integer>.Create;
  A.W := 3;
  A.N := TItem<Byte>.Create;
  A.N.W := 7;
  A.N.Put(A.N);
  Writeln(A.Put(A).Next.Pair.Two[1].All[1].W, A.N.Next.W, ' ', TItem<Integer>.Count, TItem<Word>.Count);

  O := TOther<string>.Create;
  O.W := 'o';
  O.Put(TOther<Byte>.Create).W := 5;
  Writeln(O.W, O.Next.W);

  F := TFar<Integer>.Create;
  F.M := 4;
  F.Put(F);
  G := TFarther<Char>.Create;
  G.Z := 'f';
  G.W := G;
  G.M := G;
  G.Put(G);
  Writeln(F.Next.M, G.Next.M.W.Z);

  L := TLeft<Integer>.Create;
  L.W := 8;
  L.Put(TRight<Integer>.Create).Z := 5;
  L.Next.Put(L);
  Writeln(L.Next.Next.W, L.Next.Z);

  U := TUnitItem<string>.Create;
  U.V := 'unit';
  P := TPlainItem.Create;
  P.V := 9;
  Writeln(U.Put(U).Next.V, P.Put(P).All[0].V, ' ', TPlainItem.TypeOfItem);

  T := TTree<Integer>.Create;
  T.Add(TTree<Integer>.Create);
  T[0].W := 6;
  D := TNamed<string>.Create;
  D.Add('a', TNamed<string>.Create);
  D['a'].W := 'z';
  Writeln(T[0].W, T.Count, D['a'].W, D['a'].Count);

  N := TNode<Integer>.Create;
  S := N;
  Writeln(S.Same(N), S.Same(nil));
end.
