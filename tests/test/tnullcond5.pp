{ %%FAIL }
{$mode unleashed}{$modeswitch classicprocvars}
program tnullcond5;
type TC = class function X: Integer; end; function TC.X: Integer; begin Result := 1 end; var C: TC; begin C?.X := 2; end.
