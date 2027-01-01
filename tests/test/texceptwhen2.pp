{ %FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program texceptwhen2;
uses sysutils;
begin
  { the condition is no Boolean }
  try except on E: Exception when E.Message do; end;
end.
