{ %FAIL }
{ an index from the end needs a variable, a call would run twice }
{$mode unleashed}
program tcsharp5;
function F: TArray<Integer>;
begin
  Result := nil;
end;

begin
  WriteLn(F[^1]);
end.
