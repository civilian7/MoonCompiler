{ %%FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tpattern3;
type TColor = (clRed, clGreen, clBlue); var C: TColor; begin Writeln(match C of clRed: 1; clBlue: 2; end); end.
