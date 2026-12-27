{ The empty set given to an inlined routine that tests a variable in it: the test
  was True, with range checks also internal error 2002072301. Routines not marked
  inline are inlined at -O3. Delphi 13 agrees with the values. }
type
  TDay = (Mo, Tu, We);
  TDays = set of TDay;
  TBytes32 = set of Byte;
  TChars = set of AnsiChar;
  TSmall = set of 'a'..'d';

var
  Calls, Failures: Integer;
  Day: TDay = Tu;
  Small: Byte = 7;
  Number: Integer = 300;
  Letter: AnsiChar = 'c';
  Wide: Char = 'c';

function InDays(X: TDay; S: TDays): Boolean; inline;
begin
  Result := X in S;
end;

function InBytes(X: Byte; const S: TBytes32): Boolean; inline;
begin
  Result := X in S;
end;

function NumberIn(X: Integer; S: TBytes32): Boolean; inline;
begin
  Result := X in S;
end;

function InChars(X: Char; const S: TChars): Boolean; inline;
begin
  Result := X in S;
end;

function InSmall(X: AnsiChar; S: TSmall): Boolean;
begin
  Result := X in S;
end;

function Choose(X: TDay; S: TDays): Integer; inline;
begin
  if not (X in S) then
    Result := 1
  else
    Result := 2;
end;

function Next: Byte;
begin
  Inc(Calls);
  Result := 7;
end;

procedure Check(Got, Expected: Boolean; const What: string);
begin
  if Got = Expected then
    Exit;
  WriteLn(What);
  Inc(Failures);
end;

procedure Run;
begin
  Check(InDays(Day, []), False, 'enum');
  Check(InBytes(Small, []), False, 'byte');
  Check(NumberIn(Number, []), False, 'integer');
  Check(InChars(Wide, []), False, 'char');
  Check(InSmall(Letter, []), False, 'small set');
  Check(InSmall('a', []), False, 'constant');
  Check(Choose(Day, []) = 1, True, 'condition');
  Check(InBytes(Next, []), False, 'call');
  Check(Calls = 1, True, 'called once');
  Check(InDays(Day, [Tu]), True, 'enum in');
  Check(InBytes(Small, [7]), True, 'byte in');
  Check(NumberIn(Number, [44]), False, 'integer above');
  Check(InChars(Wide, ['c']), True, 'char in');
  Check(InSmall(Letter, ['c']), True, 'small set in');
  Check(Choose(Day, [Tu]) = 2, True, 'condition in');
end;

begin
  Run;
  if Failures = 0 then
    WriteLn('INLINE_EMPTY_SET_OK');
  Halt(Failures);
end.
