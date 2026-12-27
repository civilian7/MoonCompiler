program exp_cases;
{$mode unleashed}
{$APPTYPE CONSOLE}

{ Writes arguments and results of Exp as hexadecimal bits for run_gate.py, which
  compares them with a calculation in 45 digits. The program itself checks what
  needs no reference: special values and that neighbors do not go backwards. }

const
  FirstInfinite: UInt64 = $40862E42FEFA39F0;  { 709.7827128933841 }
  FirstZero: UInt64 = $C0874910D52D3052;      { -745.1332191019412 }
  Step = 0.0054152123482453927;               { ln(2)/128 }
  Folded: array[0..3] of Double = (Exp(1), Exp(-3.3), Exp(0.5), Exp(100));

var
  Failures: Integer;

function Bits(Value: Double): UInt64;
begin
  Result := PUInt64(@Value)^;
end;

function FromBits(Value: UInt64): Double;
begin
  Result := PDouble(@Value)^;
end;

procedure Put(X: Double);
begin
  Writeln(HexStr(Int64(Bits(X)), 16), ' ', HexStr(Int64(Bits(Exp(X))), 16));
end;

procedure Expect(const Name: string; Value: Double; Expected: UInt64);
begin
  if Bits(Value) = Expected then
    Exit;
  Writeln('FAIL ', Name, ' ', HexStr(Int64(Bits(Value)), 16));
  Inc(Failures);
end;

{ the doubles from 200 below X to 200 above it }
procedure Neighbors(X: Double);
begin
  var Start := Bits(X) - 200;
  var Previous := Exp(FromBits(Start));
  for var I := 1 to 400 do
  begin
    var Value := Exp(FromBits(Start + UInt64(I)));
    if (Value <> Previous) and ((Value < Previous) <> (X < 0)) then
    begin
      Writeln('FAIL not monotonic near ', X);
      Inc(Failures);
      Exit;
    end;
    Previous := Value;
  end;
end;

procedure Special;
const
  Infinity = $7FF0000000000000;
  One = $3FF0000000000000;
begin
  Expect('0', Exp(FromBits(0)), One);
  Expect('-0', Exp(FromBits(UInt64(1) shl 63)), One);
  Expect('smallest', Exp(FromBits(1)), One);
  Expect('-smallest', Exp(FromBits(UInt64(1) shl 63 + 1)), One);
  Expect('Inf', Exp(FromBits(Infinity)), Infinity);
  Expect('-Inf', Exp(FromBits(UInt64(Infinity) + UInt64(1) shl 63)), 0);
  Expect('NaN', Exp(FromBits($7FF8000000000123)), $7FF8000000000123);
  Expect('first infinite', Exp(FromBits(FirstInfinite)), Infinity);
  Expect('largest', Exp(FromBits($7FEFFFFFFFFFFFFF)), Infinity);
  Expect('first zero', Exp(FromBits(FirstZero)), 0);
  Expect('last not zero', Exp(FromBits(FirstZero - 1)), 1);
  Expect('-largest', Exp(FromBits($FFEFFFFFFFFFFFFF)), 0);
  if Exp(FromBits(FirstInfinite - 1)) > 1.7976931348623157E308 then
    Expect('last finite', 0, Infinity);
  { a Single is calculated as a Double }
  var Small: Single := 0.1;
  var Rounded: Single := Exp(Small);
  if Rounded <> Single(Exp(Double(Small))) then
    Expect('Single', Rounded, 0);
end;

begin
  RandSeed := 1;
  Special;
  for var I := -2000 to 2000 do
    Neighbors((I + 0.5) * Step);
  for var I := -40 to 40 do
    if I <> 0 then
      Neighbors(I * 17.7);

  var Values: array[0..3] of Double := [1, -3.3, 0.5, 100];
  for var I := 0 to 3 do
  begin
    Expect('constant', Folded[I], Bits(Exp(Values[I])));
    Put(Values[I]);
  end;
  for var I := 1 to 20000 do
  begin
    Put(Random * 2 - 1);
    Put(Random * 1417 - 708);
  end;
  for var I := 1 to 5000 do
  begin
    Put(Random * 39 - 746);
    Put(Random * 0.7827 + 709);
    Put((Random(268000) - 137000 + 0.5) * Step);
    Put((Random(268000) - 137000) * Step);
    { all exponents below that of 512 }
    Put(FromBits((UInt64(Random($408)) shl 52) or (UInt64(Random($100000)) shl 32) or UInt64(Random($7FFFFFFF)) or
      (UInt64(Random(2)) shl 63)));
  end;
  for var I := 1 to 20 do
  begin
    Put(FromBits(FirstInfinite - UInt64(I)));
    Put(FromBits(FirstZero - UInt64(I)));
    Put(FromBits($C086232BDD7ABCD2 - 10 + UInt64(I)));  { the smallest normal result }
    Put(FromBits($40860000 shl 32 - 10 + UInt64(I)));   { 704, where the code takes another path }
    Put(FromBits($C0860000 shl 32 - 10 + UInt64(I)));
    Put(FromBits($3C900000 shl 32 - 10 + UInt64(I)));
  end;
  if Failures = 0 then
    Writeln('CHECKS OK');
end.
