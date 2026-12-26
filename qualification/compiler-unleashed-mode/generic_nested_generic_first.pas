unit generic_nested_generic_first;
{$ifdef FPC}{$mode unleashed}{$endif}

interface

uses
  generic_nested_generic_base;

type
  TIntMap = TMap<Integer>;

function NewNode: TMap<Integer>.TNode<Word>;
function NewPair: TMap<Integer>.TPair<Double>;

implementation

{ these names are not those the generic was written with }
const
  Secret = 'first';

function Mark(const S: string): string;
begin
  Result := 'first';
end;

function NewNode: TMap<Integer>.TNode<Word>;
begin
  Result := TMap<Integer>.TNode<Word>.Create(11, 22);
end;

function NewPair: TMap<Integer>.TPair<Double>;
begin
  Result.Key := Length(Mark(Secret));
  Result.Val := 1.5;
end;

end.
