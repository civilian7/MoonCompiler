unit generic_nested_enum_second;
{$ifdef FPC}{$mode unleashed}{$endif}

interface

uses
  generic_nested_enum_base;

function MakeSecond: TOwner<Word>;

implementation

function MakeSecond: TOwner<Word>;
begin
  Result := TOwner<Word>.Create;
  Result.State := TOwner<Word>.TState.stDone;
end;

end.
