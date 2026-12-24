{ "not" of an ordering of floating point values is not the opposite ordering: with a NaN both
  a>b and a<=b are false, so not (a>b) is true. As a value and as a condition, for each ordering,
  Single and Double, variables and a constant. Equality keeps its negation. }
{$mode delphi}
program tnotfloatcmp1;

var
  Failures: Integer;

procedure Check(AOk: Boolean; const AName: string);
begin
  if not AOk then
  begin
    WriteLn('FAIL ', AName);
    Inc(Failures);
  end;
end;

function Guard(AValue: Double): Integer;
begin
  if not (AValue > 0) then
    Exit(1);
  Result := 0;
end;

function GuardSingle(AValue: Single): Integer;
begin
  if not (AValue >= 1) then
    Exit(1);
  Result := 0;
end;

function Pick(A, B: Double): Integer;
begin
  if not (A < B) then
    Result := 1
  else
    Result := 2;
end;

var
  Zero, Nan, One, Two: Double;
  NanS, OneS: Single;
  B: Boolean;
begin
  Zero := 0;
  Nan := Zero / Zero;
  NanS := Nan;
  One := 1;
  Two := 2;
  OneS := 1;

  B := not (Nan > Zero);   Check(B, 'not (NaN > 0)');
  B := not (Nan >= Zero);  Check(B, 'not (NaN >= 0)');
  B := not (Nan < Zero);   Check(B, 'not (NaN < 0)');
  B := not (Nan <= Zero);  Check(B, 'not (NaN <= 0)');
  B := not (One > Nan);    Check(B, 'not (1 > NaN)');
  B := not (One <= Nan);   Check(B, 'not (1 <= NaN)');
  B := not (NanS > OneS);  Check(B, 'Single: not (NaN > 1)');
  B := not (NanS <= OneS); Check(B, 'Single: not (NaN <= 1)');
  B := not (Nan = Nan);    Check(B, 'not (NaN = NaN)');
  B := not (Nan <> Nan);   Check(not B, 'not (NaN <> NaN)');

  Check(Guard(Nan) = 1, 'if not (NaN > 0)');
  Check(Guard(One) = 0, 'if not (1 > 0)');
  Check(Guard(Zero) = 1, 'if not (0 > 0)');
  Check(GuardSingle(NanS) = 1, 'Single: if not (NaN >= 1)');
  Check(GuardSingle(OneS) = 0, 'Single: if not (1 >= 1)');
  Check(Pick(Nan, One) = 1, 'if not (NaN < 1) else');
  Check(Pick(One, Two) = 2, 'if not (1 < 2) else');
  Check(Pick(Two, One) = 1, 'if not (2 < 1) else');

  { the numbers as they were }
  B := not (One > Two);  Check(B, 'not (1 > 2)');
  B := not (Two > One);  Check(not B, 'not (2 > 1)');
  B := not (One <= One); Check(not B, 'not (1 <= 1)');
  if not (One < Two) then Check(False, 'if not (1 < 2)');
  while not (One >= Nan) do
  begin
    One := Nan;   { once: not (1 >= NaN) is true, then not (NaN >= NaN) is true too - leave }
    Break;
  end;
  Check(One <> One, 'while not (1 >= NaN) entered');

  if Failures > 0 then
    Halt(1);
  WriteLn('ok');
end.
