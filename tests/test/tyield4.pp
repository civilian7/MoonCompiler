{ %FAIL }
{ yield in try..except }
{$mode unleashed}
program tyield4;
function F: IEnumerable<Integer>;
begin
  try
    yield 1;
  except
  end;
end;

begin
end.
