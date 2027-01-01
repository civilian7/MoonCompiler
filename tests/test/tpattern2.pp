{ %%FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tpattern2;
type TC = class end; var C: TObject; begin if C is TC var D then ; if D = nil then ; end.
