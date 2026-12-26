unit generic_nested_generic_second;
{$ifdef FPC}{$mode unleashed}{$endif}

interface

uses
  generic_nested_generic_base;

function Twice(N: TMap<Integer>.TNode<Word>): Integer;

implementation

function Twice(N: TMap<Integer>.TNode<Word>): Integer;
begin
  Result := N.Get * 2 + N.Key;
end;

end.
