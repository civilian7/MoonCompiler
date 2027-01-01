{ %FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tlambda7;
procedure P(N: Integer); begin end;
begin
  { not a procedural type }
  P(X => X);
end.
