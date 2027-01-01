{ %FAIL }
program tternary2;

{ the other value is missing }

{$mode unleashed}

var
  A: Integer = 1;
begin
  A := A > 1 ? 2;
end.
