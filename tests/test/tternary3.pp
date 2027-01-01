{ %FAIL }
program tternary3;

{ a condition is a Boolean }

{$mode unleashed}

var
  A: Integer = 1;
begin
  A := A ? 2 : 3;
end.
