{ %FAIL }
{ the result is the sequence, not a value }
{$mode unleashed}
program tyield7;
function F: IEnumerable<Integer>;
begin
  yield 1;
  Result := nil;
end;

begin
end.
