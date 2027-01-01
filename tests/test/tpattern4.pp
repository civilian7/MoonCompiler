{ %%FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tpattern4;
type TColor = (clRed, clGreen); var C: TColor; begin Writeln(match C of clRed: 1; clGreen when ParamCount = 0: 2; end); end.
