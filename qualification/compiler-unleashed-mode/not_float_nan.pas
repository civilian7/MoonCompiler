program not_float_nan;

{ not (A > B) on floating point values is not A <= B: with a NaN both orderings are false,
  so the "not" is true. The compiler turned the one into the other (as a node, and again when
  it inverted the flags), so a guard like "if not (X > 0) then Exit" let a NaN through. }
{$mode unleashed}

function Guarded(AValue: Double): Boolean;
begin
  if not (AValue > 0) then
    Exit(True);
  Result := False;
end;

begin
  var Zero: Double := 0;
  var Nan: Double := Zero / Zero;
  var One: Double := 1;
  var NanSingle: Single := Nan;
  var A := not (Nan > Zero);
  var B := not (Nan <= Zero);
  var C := not (One < Nan);
  var D := not (NanSingle >= 1);
  var E := not (Nan = Nan);
  var F := not (One > Zero);
  WriteLn(A, ' ', B, ' ', C, ' ', D, ' ', E, ' ', F, ' ', Guarded(Nan), ' ', Guarded(One), ' ', Guarded(Zero));
end.
