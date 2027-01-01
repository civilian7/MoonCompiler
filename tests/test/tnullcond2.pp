{ %%FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tnullcond2;
var S: string; begin S := S ?? 'x'; end.
