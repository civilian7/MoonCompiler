program generic_nested_generic_units;
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

uses
  generic_nested_generic_base, generic_nested_generic_first, generic_nested_generic_second;

type
  TItem = class
  end;

var
  M: TIntMap;
  S: TMap<string>;
  N: TMap<Integer>.TNode<Word>;
  D: TMap<Integer>.TNode<Word>.TDeep<Char>;
  P: TMap<Integer>.TPair<Double>;
  C: TMap<Integer>.TChain<TItem>;
  I: TMap<Integer>.INode<Word>;
begin
  M := TIntMap.Create;
  N := NewNode;
  Writeln(N.Get, ' ', N.Key, ' ', Twice(N), ' ', Twice(TMap<Integer>.TNode<Word>.Create(1, 2)));
  P := NewPair;
  Writeln(P.Key, ' ', P.Val:3:1, ' ', P.Text);
  D := TMap<Integer>.TNode<Word>.TDeep<Char>.Create(7, 8);
  D.X := 'c';
  Writeln(D.FN, D.Dig, D.P.Val, D.P.Key);
  Writeln(M.MakeNode(5).Get, Ord(M.MakeNode(6).Kind), M.Bag.Count, M.Bag[1].Val, M.Bag[1].Key, M.Bag[1].Text);
  S := TMap<string>.Create;
  Writeln(S.MakeNode('k').Key, S.Bag[0].Key, S.Bag[0].Text, S.Root.Get = '');
  C := TMap<Integer>.TChain<TItem>.Create;
  C.Next := C;
  C.Item := TItem.Create;
  Writeln(C.Next.Next.Item.ClassName);
  I := N;
  Writeln(I.Get, I.Key, ' ', M.Apply(20, function(const A: Integer): Integer begin Result := A + 1; end));
end.
