{$mode unleashed}
program tinlinevar_real1;
{ the type of an inline variable with a real constant is Double, also when a
  Single has the value exactly }
procedure P(var X: Double); begin X := X / 3; end;
begin
  var D := 1.5; P(D);
  if D <> Double(1.5) / 3 then Halt(1);
  var E := 2.0 * 1.5; if SizeOf(E) <> 8 then Halt(2);
  var S := Single(1.5); if SizeOf(S) <> 4 then Halt(3);
  var A := [1.5, 2]; if SizeOf(A[0]) <> 8 then Halt(4);
  for var F in [1.5, 2.5] do if SizeOf(F) <> 8 then Halt(5);
end.
