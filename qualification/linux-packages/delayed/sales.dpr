library sales;

{ The library the delayed imports of this case are resolved from. }

var
  Calls: Integer;

{ six integers and eight doubles come in registers, the rest on the stack }
function SalesSum(A, B, C, D, E, F, G, H: Int64; X1, X2, X3, X4, X5, X6, X7, X8, X9: Double): Double; cdecl;
begin
  Result := A + 2 * B + 3 * C + 4 * D + 5 * E + 6 * F + 7 * G + 8 * H +
    (X1 + 2 * X2 + 3 * X3 + 4 * X4 + 5 * X5 + 6 * X6 + 7 * X7 + 8 * X8 + 9 * X9) / 1000;
end;

{ Microsoft's convention }
function SalesMs(A, B, C, D, E: Int64; X: Double): Double; ms_abi_default;
begin
  Result := A + 2 * B + 3 * C + 4 * D + 5 * E + X;
end;

function SalesCount: Integer; cdecl;
begin
  Inc(Calls);
  Result := Calls;
end;

function Race(Value: Integer): Integer; cdecl;
begin
  Result := Value + 1;
end;

exports
  SalesSum, SalesMs, SalesCount,
  Race name 'Race1', Race name 'Race2', Race name 'Race3', Race name 'Race4', Race name 'Race5',
  Race name 'Race6', Race name 'Race7', Race name 'Race8', Race name 'Race9', Race name 'Race10';

end.
