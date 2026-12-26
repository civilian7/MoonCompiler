unit generic_nested_enum_first;
{$ifdef FPC}{$mode unleashed}{$endif}

interface

uses
  generic_nested_enum_base;

function MakeFirst: TOwner<Word>;
procedure CopyFirst(S: TOwner<Word>.TState; var D: TOwner<Word>.TState);

implementation

function MakeFirst: TOwner<Word>;
begin
  Result := TOwner<Word>.Create;
  Result.State := TOwner<Word>.TState.stOpen;
  Result.Inner := TOwner<Word>.TInner.Create;
  Result.Inner.Deep := TOwner<Word>.TInner.TDeep.dpTwo;
end;

procedure CopyFirst(S: TOwner<Word>.TState; var D: TOwner<Word>.TState);
begin
  D := S;
end;

end.
