{ A real constant is a Double here as on Win64, and so is what the functions of the compiler make of all but an
  Extended. An Extended variable keeps its 80 bits. }
program realconst;

{$mode unleashed}

const
  A = 1.1;
  Sum = 0.1 + 0.2;
  Most: Currency = 922337203685477.5807;

var
  Failures: Integer;

procedure Check(const Name: ShortString; Ok: Boolean);
begin
  if Ok then
    Exit;
  Inc(Failures);
  WriteLn('FAIL ', Name);
end;

function Bits(Value: Double): Integer; overload;
begin
  Result := 64;
end;

{$ifndef WIN64}
{ on Win64 an Extended is a Double }
function Bits(Value: Extended): Integer; overload;
begin
  Result := 80;
end;
{$endif}

var
  D, E: Double;
  X: Extended;
  C: Currency;
  I, Code: Integer;
begin
  D := 1.1;
  Check('assigned = literal', D = 1.1);
  Check('assigned = named', D = A);
  Check('typed as a Double', (Bits(1.1) = 64) and (Bits(A) = 64) and (Bits(-1.5) = 64) and (Bits(1 / 3) = 64));
  D := 0.1;
  E := 0.2;
  Check('a sum folded', (D + E = Sum) and (D + E = 0.1 + 0.2) and (Sum <> 0.3));
  I := 3;
  Check('an integer divided', (I / 10 = 0.3) and (Bits(I / 10) = 64) and (Bits(I * 1.5) = 64));
  D := Pi;
  Check('Pi', (D = Pi) and (Bits(Pi) = 64));
  D := 2;
  Check('Sqrt', (Sqrt(D) = Sqrt(2.0)) and (Bits(Sqrt(2.0)) = 64) and (Bits(Sqrt(2)) = 64) and (Bits(Sqrt(D)) = 64));
  Check('functions of integers', (Bits(Ln(I)) = 64) and (Bits(Exp(1)) = 64) and (Bits(Int(2.5)) = 64) and (Bits(Abs(-2.5)) = 64));
  D := 1E22;
  Check('an integer too large', D = 10000000000000000000000);
  { halves of the 53rd bit that 64 bits hide: rounded to them first, these go the wrong way }
  D := 9007199254740993.0000000001;
  Check('a literal rounded once', D = 9007199254740994);
  Val('9007199254740993.0000000001', D, Code);
  Check('Val rounded once', (Code = 0) and (D = 9007199254740994));
  { a Currency holds more digits than a Double }
  C := 922337203685477.5807;
  Check('the largest Currency', (Int64(PInt64(@C)^) = High(Int64)) and (Int64(PInt64(@Most)^) = High(Int64)));
  C := -900000000000000.0001;
  Check('a long Currency', PInt64(@C)^ = -9000000000000000001);
  C := 900000000000000.0002;
  Check('its neighbour, the same as a Double', PInt64(@C)^ = 9000000000000000002);
  C := 900000000000000.0001;
  Check('and back', PInt64(@C)^ = 9000000000000000001);
  Val('900000000000000.0001', C, Code);
  Check('Val of a Currency', (Code = 0) and (PInt64(@C)^ = 9000000000000000001));
  Val('922337203685477.5808', C, Code);
  Check('Val of a Currency out of range', Code <> 0);
  C := 0.07;
  Check('a Currency next to a constant', (C = 0.07) and (C * 100 = 7) and (PInt64(@C)^ = 700));
  C := 1 / 8;
  Check('an expression', PInt64(@C)^ = 1250);
  X := 2;
{$ifdef WIN64}
  Check('an Extended variable', (Bits(X) = 64) and (Sqrt(X) = Sqrt(2.0)));
{$else}
  Check('an Extended variable', (Bits(X) = 80) and (Bits(Sqrt(X)) = 80) and (Bits(X * 1.1) = 80) and (Sqrt(X) <> Sqrt(2.0)));
{$endif}
  WriteLn('failures=', Failures);
  if Failures > 0 then
    Halt(1);
end.
