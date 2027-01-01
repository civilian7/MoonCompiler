{ %FAIL }
program tnullable3;

{ Integer? does not become an Integer by itself }

{$mode unleashed}

var
  A: Integer?;
  B: Integer;
begin
  B := A;
end.
