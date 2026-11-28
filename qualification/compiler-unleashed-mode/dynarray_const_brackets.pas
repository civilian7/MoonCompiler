program dynarray_const_brackets;

{ Delphi's typed dynamic-array constant with brackets; the FPC parentheses
  form still works, and an empty [] is nil. }
{$mode unleashed}

const
  Keywords: TArray<string> = ['SELECT', 'FROM', 'WHERE'];
  Numbers: array of Integer = (1, 2);
  Nothing: TArray<Integer> = [];

begin
  WriteLn(Length(Keywords), ' ', Keywords[2], ' ', Numbers[1], ' ', Length(Nothing));
end.
