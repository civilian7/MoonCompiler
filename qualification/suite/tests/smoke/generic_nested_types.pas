program generic_nested_types;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$mode unleashed}

{ Generic types nested in generic types: from another unit, as parameters and results of generic methods,
  in expressions, as ancestors, and naming the type they are nested in. The compiler ended abnormally or with
  an internal error on these. The expected text is what dcc64 37.0 gives. }

uses SysUtils, TypInfo, Generics.Collections, generic_nested_types_unit;

var
  Text: string;

procedure Log(const A: array of const);
var
  I: Integer;
begin
  for I := 0 to High(A) do
    case A[I].VType of
      vtInteger: Text := Text + IntToStr(A[I].VInteger);
      vtInt64: Text := Text + IntToStr(A[I].VInt64^);
      vtBoolean: Text := Text + BoolToStr(A[I].VBoolean, True);
      vtChar: Text := Text + Char(A[I].VChar);
      vtWideChar: Text := Text + A[I].VWideChar;
      vtUnicodeString: Text := Text + string(A[I].VUnicodeString);
    else
      Text := Text + '?';
    end;
  Text := Text + '|';
end;

procedure Check(const Name, Expected: string);
begin
  if Text <> Expected then
  begin
    WriteLn('FAIL ', Name, ': ', Text);
    Halt(1);
  end;
  Text := '';
end;


procedure Run_na1;
var
  O: TOuter<Integer>; S: TOuter<string>; P: TArray<TOuter<Integer>.TNode<string>>; N: TOuter<Integer>.TNode<Byte>; X: Integer;
  L: TOuter<Integer>.TList2; It: TOuter<string>.TItem;
begin
  O := TOuter<Integer>.Create; O.Add(4); O.Add(5);
  S := O.Map<string>(function(const A: Integer): string begin Result := 'v' + IntToStr(A) end);
  Log([S.Data[1]]);
  P := O.Pairs<string>(function(const A: Integer): string begin Result := 'p' + IntToStr(A) end);
  Log([P[1].Key, P[1].Value, P[1].Show]);
  N := TOuter<Integer>.Make<Byte>(3, 9); N := O.First<Byte>(N);
  Log([N.Key, N.Value]);
  X := 0; for var V in O do Inc(X, V); Log([X]);
  L := O.All; Log([L[0].Key, L[0].Value]);
  It.Value := 'it'; It.Next := @It; Log([It.Next^.Value]);
end;

type
  TTree<K, V> = class
  public type
    TKind = (tkA, tkB);
    TPairs = TList<TPair<K, V>>;
    TVisit = reference to procedure(const AKey: K; const AValue: V);
    TBranch<X> = class
      Kids: TObjectList<TBranch<X>>;
      Item: X;
      Pair: TPair<X, TPair<K, V>>;
      function Collect<Y>(const F: TFunc<X, Y>): TList<TPair<Y, TBranch<X>>>;
      constructor Create(const AItem: X);
    end;
  public
    class function Walk<R>(const A: TDictionary<K, TList<V>>; const F: TFunc<TPair<K, TList<V>>, R>): TArray<R>; static;
    class function Tree<X>(const A: TArray<X>): TBranch<X>; static;
    class function Kind(A: TKind): TKind; static;
    procedure Each(const A: TPairs; const F: TVisit);
  end;
class function TTree<K, V>.Walk<R>(const A: TDictionary<K, TList<V>>; const F: TFunc<TPair<K, TList<V>>, R>): TArray<R>;
var P: TPair<K, TList<V>>;
begin
  Result := nil;
  for P in A do Result := Result + [F(P)];
end;
class function TTree<K, V>.Tree<X>(const A: TArray<X>): TBranch<X>;
var I: X;
begin
  Result := TBranch<X>.Create(A[0]);
  for I in A do Result.Kids.Add(TBranch<X>.Create(I));
end;
class function TTree<K, V>.Kind(A: TKind): TKind;
begin
  if A = tkA then Result := tkB else Result := tkA;
end;
procedure TTree<K, V>.Each(const A: TPairs; const F: TVisit);
var P: TPair<K, V>;
begin
  for P in A do F(P.Key, P.Value);
end;
constructor TTree<K, V>.TBranch<X>.Create(const AItem: X);
begin
  Kids := TObjectList<TBranch<X>>.Create; Item := AItem;
end;
function TTree<K, V>.TBranch<X>.Collect<Y>(const F: TFunc<X, Y>): TList<TPair<Y, TBranch<X>>>;
var B: TBranch<X>;
begin
  Result := TList<TPair<Y, TBranch<X>>>.Create;
  for B in Kids do Result.Add(TPair<Y, TBranch<X>>.Create(F(B.Item), B));
end;
type TT = TTree<Integer, string>;

procedure Run_na2;
var B: TT.TBranch<Byte>; L: TList<TPair<string, TT.TBranch<Byte>>>; D: TDictionary<Integer, TList<string>>; PP: TT.TPairs; T: TT; Names: TArray<string>;
begin
  B := TT.Tree<Byte>([1, 2, 3]);
  L := B.Collect<string>(function(A: Byte): string begin Result := 'b' + IntToStr(A) end);
  Log([L.Count, L[2].Key, L[2].Value.Item]);
  D := TDictionary<Integer, TList<string>>.Create; D.Add(7, TList<string>.Create); D[7].Add('z');
  Names := TT.Walk<string>(D, function(P: TPair<Integer, TList<string>>): string begin Result := IntToStr(P.Key) + P.Value[0] end);
  Log([Names[0]]);
  Log([Ord(TT.Kind(TT.TKind.tkA))]);
  PP := TT.TPairs.Create; PP.Add(TPair<Integer, string>.Create(5, 'five')); T := TT.Create;
  T.Each(PP, procedure(const K: Integer; const V: string) begin Log([K, V]) end);
end;

type
  TPair2<A, B> = record X: A; Y: B; end;
  TForms<T> = class
  public type
    TNode<K> = record Key: K; Value: T; class function Make(const A: K; const B: T): TNode<K>; static; end;
    TSub<K> = class Item: K; Own: T; constructor Create(const A: K); class function Size: Integer; class var Count: Integer; type TLeaf<L> = class V: L; K2: K; end; end;
    TArr<K> = array of TNode<K>;
    TFix<K> = array[0..2] of K;
    TProc<K> = procedure(const A: K; const B: T);
    TFun<K> = reference to function(const A: K): T;
    TSome = (one, two);
  end;
class function TForms<T>.TNode<K>.Make(const A: K; const B: T): TNode<K>; begin Result.Key := A; Result.Value := B end;
constructor TForms<T>.TSub<K>.Create(const A: K); begin Item := A; Inc(Count) end;
class function TForms<T>.TSub<K>.Size: Integer; begin Result := SizeOf(K) * 10 + SizeOf(T) end;

procedure Run_e1;
var
  A: TForms<Integer>.TArr<Byte>; B: TPair2<TForms<Byte>.TNode<Word>, TForms<Word>.TSub<Byte>>;
  F: TForms<Integer>.TFun<string>; O: TObject; I: Integer; P: Pointer; X: TForms<Word>.TFix<Int64>;
const
  C: TForms<Integer>.TNode<Byte> = (Key: 5; Value: 6);
  Z = SizeOf(TForms<Integer>.TNode<Byte>) + 1;
begin
  A := [TForms<Integer>.TNode<Byte>.Make(1, 2), TForms<Integer>.TNode<Byte>.Make(3, 4)];
  Log([A[0].Key + A[1].Value, C.Key, Z]);
  A := TForms<Integer>.TArr<Byte>.Create(C, C, C); Log([Length(A)]);
  B.Y := TForms<Word>.TSub<Byte>.Create(9); B.X := TForms<Byte>.TNode<Word>.Make(700, 8);
  Log([B.Y.Item, B.X.Key, TForms<Word>.TSub<Byte>.Count, TForms<Word>.TSub<Word>.Count]);
  F := function(const S: string): Integer begin Result := Length(S) end; Log([F('four')]);
  O := TForms<Word>.TSub<Byte>.TLeaf<string>.Create; TForms<Word>.TSub<Byte>.TLeaf<string>(O).V := 'leaf';
  Log([(O as TForms<Word>.TSub<Byte>.TLeaf<string>).V, O is TForms<Word>.TSub<Byte>.TLeaf<Byte>]);
  if (O is TForms<Word>.TSub<Byte>.TLeaf<string>) and not (O is TForms<Byte>.TSub<Byte>) then Log(['yes']);
  Log([TForms<Word>.TSub<Byte>.Size + TForms<Byte>.TSub<Int64>.Size * 2]);
  Log([1 + TForms<Word>.TSub<Byte>.Size, TForms<Word>.TSub<Byte>.Size < TForms<Byte>.TSub<Int64>.Size]);
  I := 3; if I < TForms<Word>.TSub<Byte>.Size then Log(['less']);
  P := TypeInfo(TForms<Integer>.TNode<Byte>); Log([P <> nil, SizeOf(X), High(X)]);
  Log([SizeOf(TPair2<TForms<Byte>.TNode<Int64>, TPair2<Byte, TForms<Byte>.TFix<Byte>>>)]);
  B := Default(TPair2<TForms<Byte>.TNode<Word>, TForms<Word>.TSub<Byte>>); Log([B.X.Key]);
  O := TForms<TForms<Byte>.TNode<Word>>.TSub<TForms<Byte>.TNode<Word>>.Create(TForms<Byte>.TNode<Word>.Make(3, 4));
  Log([TForms<TForms<Byte>.TNode<Word>>.TSub<TForms<Byte>.TNode<Word>>(O).Item.Key]);
  Log([Ord(TForms<Byte>.TSome.two)]);
  for var Q: TForms<Integer>.TNode<Byte> in A do Log([Q.Key]); Log([]);
end;

type
  TBases<T> = class
  public type
    TSub<K> = class(TList<T>) public Tag: K; end;
    TSub2<K> = class(TSub<TPair<K, T>>) function Get(const A: T): TPair<K, T>; end;
    ISub<K> = interface(IEnumerable<T>) function G: TPair<K, T>; end;
    TPtr<K> = record type PNode = ^TNode; TNode = record Next: PNode; V: T; Q: K; end; var Head: PNode; end;
    THlp<K: class> = class function Get<Z>(const A: Z; const B: K): TPair<Z, TPair<K, T>>; end;
  end;
function TBases<T>.TSub2<K>.Get(const A: T): TPair<K, T>; begin Result := Tag; Result.Value := A end;
function TBases<T>.THlp<K>.Get<Z>(const A: Z; const B: K): TPair<Z, TPair<K, T>>; begin Result.Key := A; Result.Value.Key := B; Result.Value.Value := Default(T) end;

procedure Run_g1;
var S: TBases<Integer>.TSub<string>; Q: TBases<Byte>.TSub2<string>; P: TBases<Integer>.TPtr<string>; H: TBases<Integer>.THlp<TObject>;
begin
  S := TBases<Integer>.TSub<string>.Create; S.Tag := 't'; S.Add(4); Log([S.Tag, S[0]]);
  Q := TBases<Byte>.TSub2<string>.Create; Q.Tag := TPair<string, Byte>.Create('q', 1); Log([Q.Get(7).Key, Q.Get(7).Value]);
  New(P.Head); P.Head^.V := 3; P.Head^.Q := 'z'; P.Head^.Next := P.Head; Log([P.Head^.Next^.Q, P.Head^.Next^.V]);
  H := TBases<Integer>.THlp<TObject>.Create; Log([H.Get<string>('a', nil).Key, H.Get<Byte>(4, nil).Value.Value]);
end;

type
  TBox<T> = record V: T; end;
  TUnused<T> = class
  public type
    TNode<K> = record Key: K; Value: T; end;
    TPlain = record P: T; end;
  end;
type
  TFoo<T> = record
  type
    TMid<U> = class public type TLow<V> = record A: T; B: U; C: V; end; TEnd = record D: U; end; class function Q: Integer; static; end;
  end;
class function TFoo<T>.TMid<U>.Q: Integer; begin Result := SizeOf(U) + 10 * SizeOf(T) end;

procedure Run_q7;
var A: TBox<TFoo<Byte>.TMid<Word>.TLow<Integer>>; B: TBox<TFoo<Byte>.TMid<Word>.TEnd>; O: TObject;
begin
  A.V.C := 7; B.V.D := 8; Log([A.V.C, B.V.D, SizeOf(A), SizeOf(TFoo<Byte>.TMid<Word>.TLow<Integer>)]);
  Log([TFoo<Byte>.TMid<Word>.Q]); O := TFoo<Byte>.TMid<Word>.Create; Log([O is TFoo<Byte>.TMid<Word>, O is TFoo<Byte>.TMid<Byte>]);
  Log([TFoo<Byte>.TMid<Word>(O).Q, (O as TFoo<Byte>.TMid<Word>).ClassName <> '']);
end;

type TN<T> = record V: T; function M<Q>(const X: Q): TN<Q>; end;
function TN<T>.M<Q>(const X: Q): TN<Q>; begin Result.V := X end;

procedure Run_k3;
var A: TN<Byte>;
begin Log([A.M<string>('q').V, 'x']) end;


type TDeep<T2> = class type N3<T4> = class type N5<T6> = record F: N3<T6>; end; end; end;

procedure Run_s1;
begin Log([SizeOf(TDeep<Byte>.N3<Word>.N5<Word>)]) end;


type TBack<T2> = class type N5<T6> = record F: TBack<T6>; end; end;

procedure Run_s3;
begin Log([SizeOf(TBack<Byte>.N5<Word>)]) end;


type TBackArray<T2> = class type N5<T6> = array of TBackArray<T6>; end;

procedure Run_s5;
begin Log([SizeOf(TBackArray<Byte>.N5<Word>)]) end;

{ An overload that only the specialization can choose: a key of any type or a pointer to a node. }
type
  TStore<K, V> = class
  public type
    TNode = record Key: K; Value: V; end;
    PNode = ^TNode;
  public
    Node: TNode;
    function Find(const Key: K): PNode;
    function Take(const Key: K; Dispose: Boolean = True): TNode; overload;
    function Take(const Item: PNode; Dispose: Boolean = True): TNode; overload;
  end;
  TKeys<T> = class(TStore<T, Byte>)
  end;
  TSorted<T> = class
    Keys: TKeys<T>;
    function Extract(const Key: T): T;
  end;

function TStore<K, V>.Find(const Key: K): PNode;
begin
  Node.Key := Key;
  Result := @Node;
end;

function TStore<K, V>.Take(const Key: K; Dispose: Boolean): TNode;
begin
  Log(['key']);
  Result := Node;
end;

function TStore<K, V>.Take(const Item: PNode; Dispose: Boolean): TNode;
begin
  Log(['node']);
  Result := Item^;
end;

function TSorted<T>.Extract(const Key: T): T;
var
  Node: TKeys<T>.PNode;
begin
  Node := Keys.Find(Key);
  Result := Keys.Take(Node).Key;
end;

procedure Run_Overload;
var
  Sorted: TSorted<string>;
begin
  Sorted := TSorted<string>.Create;
  Sorted.Keys := TKeys<string>.Create;
  Log([Sorted.Extract('a')]);
end;

begin
  Run_Overload; Check('overload', 'node|a|');
  Run_na1; Check('na1', 'v5|p55node8,4|34|9|k4|it|');
  Run_na2; Check('na2', '3b33|7z|1|5five|');
  Run_e1; Check('e1', '559|3|970010|4|leafFalse|yes|174|13True|less|True242|24|0|3|1|5|5|5||');
  Run_g1; Check('g1', 't4|q7|z3|a0|');
  Run_q7; Check('q7', '7888|12|TrueFalse|12True|');
  Run_k3; Check('k3', 'qx|');
  Run_s1; Check('s1', '8|');
  Run_s3; Check('s3', '8|');
  Run_s5; Check('s5', '8|');
  WriteLn('GENERIC_NESTED_TYPES_OK');
end.
