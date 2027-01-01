{$mode unleashed}
program tgenericarrcat1;
{ adding to an array of a managed type in the body of a generic: internal error }
function Gen<T>(const X: T): Integer;
begin
  var R: TArray<string>;
  R := R + ['a'];
  R := R + ['b'];
  Result := Length(R) + SizeOf(X);
end;
begin
  if Gen<Int64>(1) <> 10 then Halt(1);
end.
