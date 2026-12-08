program inline_var_small_int;

{ An inline variable inferred from a Word or Byte value is a Word or Byte (Delphi): it is passed to a var Word
  parameter. A small constant still infers Integer (300 * 300 does not wrap). }
{$mode unleashed}

procedure Bump(var AValue: Word);
begin
  Inc(AValue);
end;

procedure Run(AKey: Word; ASmall: Byte);
begin
  var Pressed := AKey;
  Bump(Pressed);
  var Copied := ASmall;
  var Constant := 300;
  WriteLn(Pressed, ' ', SizeOf(Copied), ' ', Constant * Constant);
end;

begin
  Run(4, 7);
end.
