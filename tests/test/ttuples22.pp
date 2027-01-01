{ %FAIL }
{$mode unleashed}
program ttuples22;

{ a field of a constant record is no target }

type
  TPair = record
    X, Y: Integer;
  end;

procedure Change(const A: TPair);
begin
  (A.X, A.Y) := (1, 2);
end;

begin
end.
