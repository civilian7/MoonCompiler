{ %%FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tnullcond4;
type TC = class X: Integer; end; TR = record X: Integer; end; var R: TR; begin Writeln(R?.X); end.
