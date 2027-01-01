{ %FAIL }
program tnullable6;

{ a Boolean? is no condition }

{$mode unleashed}

var
  A: Boolean?;
begin
  if A then
    Halt(1);
end.
