{ %FAIL }
{ a var parameter is gone when the body runs }
{$mode unleashed}
program tyield6;
function F(var N: Integer): IEnumerable<Integer>;
begin
  yield N;
end;

begin
end.
