{ %FAIL }
program tnullable7;

{ a var parameter takes the nullable type itself }

{$mode unleashed}

procedure P(var A: Integer?);
begin
end;

var
  B: Integer;
begin
  P(B);
end.
