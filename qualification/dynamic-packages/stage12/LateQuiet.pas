unit LateQuiet;

{$mode delphi}

{ threadvars in a unit that has no initialization and no finalization: it is not in the package's INITFINAL
  table, its list is found among the package's exports all the same }

interface

function Bump: Integer;

implementation

threadvar
  Depth: Integer;
  Other: Integer;

function Bump: Integer;
begin
  Inc(Depth);
  Other := 100;
  Result := Depth;
end;

end.
