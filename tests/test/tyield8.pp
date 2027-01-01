{ %FAIL }
{ yield needs a value }
{$mode unleashed}
program tyield8;
function F: IEnumerable<Integer>;
begin
  yield 1;
  yield;
end;

begin
end.
