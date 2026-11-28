unit HlpMiddle;

{ --helper-units: uses HlpBase without passing it on; a unit using only this
  one still has HlpBase among its dependencies. }

interface

uses
  HlpBase;

function MakeShape: TShape;

implementation

function MakeShape: TShape;
begin
  Result := TShape.Create;
  Result.FSize := 5;
end;

end.
