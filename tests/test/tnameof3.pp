{ %%FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tnameof3;
type TC = class end; begin Writeln(NameOf(TC.Missing)); end.
