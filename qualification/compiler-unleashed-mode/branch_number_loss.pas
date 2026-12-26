{ Number types that were combined before although the result does not hold every
  value of both: they still compile and each gives a warning. }
program branch_number_loss;

{$mode unleashed}

var
  B: Boolean = True;
  N: Integer = 16777217; I64: Int64 = 5; U64: UInt64 = 6; Cur: Currency = 12.3456;
  Sgl: Single = 0.5; Dbl: Double = 0.1234567;

begin
  WriteLn((if B then N else Sgl):0:0);
  WriteLn((if B then I64 else Dbl):0:4);
  WriteLn((if B then Dbl else U64):0:4);
  WriteLn(if B then I64 else U64);
  WriteLn(if B then U64 else -1);
  WriteLn((if B then Cur else I64):0:4);
  WriteLn((if B then Cur else Dbl):0:4);
  WriteLn((if B then Dbl else Cur):0:4);
  WriteLn((if B then Cur else Sgl):0:4);
  WriteLn((if B then 0.5 else Cur):0:4);
  WriteLn((if B then 9007199254740993 else Dbl):0:0);
  WriteLn((if B then Cur else 0.12345):0:4);
end.
