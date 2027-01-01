{ %FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tnamedarg2;
procedure P(A: Integer; B: Integer = 2); begin end;
begin
  { no parameter of this name }
  P(1, D := 2);
end.
