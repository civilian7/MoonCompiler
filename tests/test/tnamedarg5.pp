{ %FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tnamedarg5;
procedure P(A: Integer; B: Integer = 2); begin end;
begin
  { an argument without a name after one with a name }
  P(A := 1, 2);
end.
