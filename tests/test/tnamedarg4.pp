{ %FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tnamedarg4;
procedure P(A: Integer; B: Integer = 2); begin end;
begin
  { A has two arguments }
  P(1, A := 2);
end.
