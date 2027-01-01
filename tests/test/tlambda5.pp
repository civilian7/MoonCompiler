{ %FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tlambda5;
begin
  { nothing gives the lambda a type }
  var F := X => 1;
end.
