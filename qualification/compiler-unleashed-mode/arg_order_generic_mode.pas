program arg_order_generic_mode;

{ Left to right is the order of code written in unleashed mode. A generic from a Delphi-mode unit,
  specialized here, keeps that unit's order: TDictionary.Add lost entries when its calls were
  ordered by the mode of the unit specializing it. }
{$mode unleashed}

uses
  argorder_delphi_generic;

begin
  var Finder := TFinder<Integer>.Create;
  WriteLn(Finder.Run);
  Finder.Free;
end.
