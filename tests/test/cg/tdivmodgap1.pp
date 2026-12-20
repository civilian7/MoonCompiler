{ %OPT=-O3 }
{ I div D and I mod D share one hardware division (tdivmodpair1), also when other instructions (saving or adding
  the quotient) lie between the two: the results must be those of separate divisions, for 32 and 64
  bit, signed and unsigned, with negative operands and at the limits. }
program tdivmodgap1;

{$mode objfpc}
{$Q-}{$R-}

function SumSigned(I, D: Integer): Int64;
begin
  Result := (I div D) + (I mod D);
end;

function MixSigned(I, D: Integer): Integer;
var
  Q: Integer;
begin
  Q := I div D;
  Result := Q * 1000 + (I mod D);
end;

function SumSigned64(I, D: Int64): Int64;
begin
  Result := (I div D) * 3 + (I mod D);
end;

function SumUnsigned(I, D: Cardinal): QWord;
begin
  Result := QWord(I div D) * 7 + (I mod D);
end;

function SumUnsigned64(I, D: QWord): QWord;
begin
  Result := (I div D) xor (I mod D);
end;

function Accumulate(N, D: Integer): Int64;
var
  I: Integer;
begin
  Result := 0;
  for I := -N to N do
    Result := Result + (I div D) + (I mod D) + (I div 10) + (I mod 10);
end;

function Reference(N, D: Integer): Int64;
var
  I, Q, R: Integer;
begin
  Result := 0;
  for I := -N to N do
  begin
    Q := 0;
    R := I;
    { truncating division done by hand }
    while (R >= Abs(D)) or (R <= -Abs(D)) do
      if (R > 0) = (D > 0) then
      begin
        Dec(R, D);
        Inc(Q);
      end
      else
      begin
        Inc(R, D);
        Dec(Q);
      end;
    Result := Result + Q + R + (I div 10) + (I mod 10);
  end;
end;

begin
  if SumSigned(100, 7) <> 16 then halt(1);
  if SumSigned(-100, 7) <> -16 then halt(2);
  if SumSigned(100, -7) <> -12 then halt(3);
  if SumSigned(Low(Integer), 3) <> -715827882 + -2 then halt(4);
  if SumSigned(High(Integer), High(Integer)) <> 1 then halt(5);
  if MixSigned(-12345, 100) <> -123045 then halt(6);
  if SumSigned64(Low(Int64), 10) <> (Low(Int64) div 10) * 3 - 8 then halt(7);
  if SumSigned64(-7, 2) <> -10 then halt(8);
  if SumUnsigned(High(Cardinal), 10) <> QWord(429496729) * 7 + 5 then halt(9);
  if SumUnsigned64(High(QWord), 3) <> (High(QWord) div 3) xor 0 then halt(10);
  if Accumulate(5000, 7) <> Reference(5000, 7) then halt(11);
  if Accumulate(5000, -3) <> Reference(5000, -3) then halt(12);
  writeln('ok');
end.
