{ %FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tlambda6;
type TFn = reference to function(X: Integer): Integer;
procedure P(F: TFn); begin end;
begin
  { two parameters for one }
  P((A, B) => A);
end.
