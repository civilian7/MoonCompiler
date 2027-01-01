{ %%FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tnullcond3;
var N: Integer; begin N ??= 3; end.
