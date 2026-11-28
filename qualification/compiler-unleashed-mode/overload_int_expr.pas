program overload_int_expr;

{ An Integer expression (AY + 4 is computed at native size) to an overload
  pair Integer / Single picks Integer, as in Delphi: unleashed ranks overloads
  the way Delphi mode does. }
{$mode unleashed}

function Sc(AValue: Integer): Integer; overload;
begin
  Result := AValue * 2;
end;

function Sc(AValue: Single): Single; overload;
begin
  Result := -1;
end;

begin
  var AY: Integer := 5;
  var B: Integer := 6;
  WriteLn(Sc(AY), ' ', Sc(AY + 4), ' ', Sc(AY + B));
end.
