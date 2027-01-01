{ %FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tnamedarg3;
procedure P(A: Integer; B: Integer = 2); begin end;
begin
  { A has no argument }
  P(B := 2);
end.
