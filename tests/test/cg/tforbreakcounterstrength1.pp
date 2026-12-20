{ %OPT=-O3 }
program tforbreakcounterstrength1;

{ The counter of a for loop left by Break is read after the loop.  Strength
  reduction of the array access in the body builds a new for node and
  first-passes it alone; the observer flags solved on that subtree did not
  see the read behind the loop, and counter reversal then handed the
  reversed counter to it: NoOuter(7) answered 7 instead of 4, and the loop
  of OuterWhile never ended (the compiler built with -O3 hung in
  tai_align.calculatefillbuf, which has this shape). }

{$mode objfpc}

const
  Sizes: array[0..10] of LongInt = (11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1);
  Names: array[0..10] of string[11] = (
    '12345678901', '1234567890', '123456789', '12345678', '1234567',
    '123456', '12345', '1234', '123', '12', '1');

function NoOuter(Size: LongInt): LongInt;
var
  J: LongInt;
begin
  for J := Low(Sizes) to High(Sizes) do
    if Size >= Sizes[J] then
      break;
  Result := J;
end;

function OuterWhile(Size: LongInt): LongInt;
var
  J, Guard: LongInt;
begin
  Result := 0;
  Guard := 0;
  while Size > 0 do
    begin
      for J := Low(Sizes) to High(Sizes) do
        if Size >= Sizes[J] then
          break;
      Dec(Size, Sizes[J]);
      Inc(Result);
      Inc(Guard);
      if Guard > 1000 then
        Exit(-1);
    end;
end;

function OuterRepeat(Size: LongInt): LongInt;
var
  J, Guard: LongInt;
begin
  Result := 0;
  Guard := 0;
  repeat
    for J := Low(Sizes) to High(Sizes) do
      if Size >= Sizes[J] then
        break;
    Dec(Size, Sizes[J]);
    Inc(Result);
    Inc(Guard);
    if Guard > 1000 then
      Exit(-1);
  until Size <= 0;
end;

function FillPieces(Size: Byte): LongInt;
var
  J, Guard: LongInt;
  LocalSize: Byte;
begin
  Result := 0;
  Guard := 0;
  LocalSize := Size;
  while LocalSize > 0 do
    begin
      for J := Low(Names) to High(Names) do
        if LocalSize >= Length(Names[J]) then
          break;
      Dec(LocalSize, Length(Names[J]));
      Inc(Result);
      Inc(Guard);
      if Guard > 1000 then
        Exit(-1);
    end;
end;

procedure Check(Actual, Expected, Code: LongInt);
begin
  if Actual <> Expected then
    begin
      WriteLn('case ', Code, ': ', Actual, ' instead of ', Expected);
      Halt(Code);
    end;
end;

begin
  Check(NoOuter(7), 4, 1);
  Check(NoOuter(11), 0, 2);
  Check(NoOuter(1), 10, 3);
  Check(OuterWhile(23), 3, 4);
  Check(OuterRepeat(23), 3, 5);
  Check(FillPieces(23), 3, 6);
  Check(FillPieces(7), 1, 7);
  Check(FillPieces(31), 3, 8);
  WriteLn('ok');
end.
