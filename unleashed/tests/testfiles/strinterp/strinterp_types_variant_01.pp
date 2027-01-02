program strinterp_types_variant_01;
{$mode unleashed}
uses variants;
type
  TRow = record
    Cell: Variant;
  end;
function Given: Variant;
begin
  Result := 'given';
end;
procedure Check(const Got, Wanted: string);
begin
  if Got <> Wanted then
  begin
    WriteLn('got ', Got, ' wanted ', Wanted);
    Halt(1);
  end;
end;
var
  V: Variant;
  O: OleVariant;
  Row: TRow;
  Cells: array[0..1] of Variant;
begin
  V := 5;
  Check($'[{V}]', '[5]');
  Check($'[{V:4}]', '[   5]');
  Check($'[{V + 1}]', '[6]');
  V := 'text';
  Check($'{V}-{V}', 'text-text');
  V := True;
  Check($'{V}', 'True');
  V := 1.5;
  Check($'{V}', '1.5');
  V := Null;
  Check($'[{V}]', '[]');
  V := Unassigned;
  Check($'[{V}]', '[]');
  O := 7;
  Check($'{O}', '7');
  Row.Cell := Int64(1) shl 40;
  Check($'{Row.Cell}', '1099511627776');
  Cells[0] := 1;
  Cells[1] := 'b';
  Check($'{Cells}', '[1, b]');
  Check($'{Given}', 'given');
end.
