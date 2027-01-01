{ %FAIL }
program tnullable5;

{ Value is read-only }

{$mode unleashed}

var
  A: Integer?;
begin
  A.Value := 3;
end.
