{ %FAIL }
program tternary4;

{ the values have no type in common }

{$mode unleashed}

var
  A: Integer = 1;
begin
  A := A > 1 ? 2 : TObject.Create;
end.
