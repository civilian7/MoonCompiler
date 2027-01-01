{ %FAIL }
{ yield in a function that returns no sequence }
{$mode unleashed}
program tyield5;
function F: Integer;
begin
  yield 1;
end;

begin
end.
