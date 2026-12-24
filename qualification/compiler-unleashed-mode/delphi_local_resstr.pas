{ Delphi accepts these and so does the unleashed mode (not only {$mode delphi}): a resourcestring inside a routine
  (a constant there), and a unary plus before a Variant (a line that begins with "+" after one that ends with it). }
program delphi_local_resstr;

function Given: Variant;
begin
  Result := 'given';
end;

procedure Show;
resourcestring
  SLocal = 'local';
var
  V: Variant;
begin
  V := 'a ' +
    + Given;
  WriteLn(SLocal, ' ', V);
end;

begin
  Show;
end.
