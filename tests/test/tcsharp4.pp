{ %FAIL }
{ records with a field that cannot be compared }
{$mode unleashed}
program tcsharp4;
type
  TFloor = record
    case Boolean of
      True: (A: Integer);
      False: (B: Single);
  end;
var
  X, Y: TFloor;
begin
  if X = Y then;
end.
