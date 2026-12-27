program inline_empty_actuals;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$mode unleashed}
{ nil and [] given to an inlined routine that indexes the array or asks for its
  high bound: internal errors 2002032219 and 2019050512. Strings, open arrays,
  interfaces and pointers beside them. }
uses
  SysUtils;
type
  IThing = interface
    function Name: string;
  end;
  TBytes = array of Byte;
  TNames = array of string;
  TProc = reference to function: Integer;
  TPoint = record X, Y: Integer; end;
  TPoints = array of TPoint;
  TGrid = array of array of Integer;
  TObj = class
    F: Integer;
    class function Hex(const A: TBytes): string; inline;
  end;
  TBox<T> = class
    class function Sum(const A: TArray<T>): Integer; inline;
  end;

class function TObj.Hex(const A: TBytes): string;
begin
  Result := '';
  for var I := 0 to High(A) do
    Result := Result + IntToHex(A[I], 2);
end;

class function TBox<T>.Sum(const A: TArray<T>): Integer;
begin
  Result := Length(A);
  for var I := 0 to Length(A) - 1 do
    if SizeOf(A[I]) > 0 then Inc(Result);
end;

function HexVal(A: TBytes): string; inline;
var I: Integer;
begin
  Result := '';
  for I := 0 to Length(A) - 1 do Result := Result + IntToHex(A[I], 2);
end;

function Fixed(const A: TBytes): Integer; inline;
begin
  if Length(A) > 2 then Result := A[2] else Result := -1;
end;

function Join(const A: TNames): string; inline;
begin
  Result := '';
  for var S in A do Result := Result + S;
  if Length(A) > 0 then Result := Result + A[0];
end;

function Wide(const A: TPoints): Integer; inline;
begin
  Result := 0;
  for var I := 0 to High(A) do Inc(Result, A[I].Y);
end;

function Grid(const A: TGrid; I: Integer): Integer; inline;
begin
  Result := 0;
  if I < Length(A) then Result := A[I][I] + A[I, 1];
end;

function Put(A: TBytes; I: Integer): Integer; inline;
begin
  if I < Length(A) then A[I] := 5;
  Result := Length(A);
end;

function Open(const A: array of Integer): Integer; inline;
begin
  Result := Length(A);
  for var I := 0 to High(A) do Inc(Result, A[I]);
end;

function Chars(const S: string): Integer; inline;
begin
  Result := Length(S);
  for var I := 1 to Length(S) do Inc(Result, Ord(S[I]));
end;

function CharsA(const S: AnsiString): Integer; inline;
begin
  Result := Length(S);
  for var I := 1 to Length(S) do Inc(Result, Ord(S[I]));
end;

function Zero(P: PChar): Integer; inline;
begin
  Result := 0;
  if P <> nil then Result := Ord(P[0]) + Ord(P^);
end;

function PtrArr(P: PInteger; I: Integer): Integer; inline;
begin
  Result := 0;
  if P <> nil then Result := P^ + PInteger(PByte(P) + I)^;
end;

function Named(const T: IThing): string; inline;
begin
  if Assigned(T) then Result := T.Name else Result := 'none';
end;

function Call(const P: TProc): Integer; inline;
begin
  if Assigned(P) then Result := P() else Result := -1;
end;

function Obj(O: TObj): Integer; inline;
begin
  if O <> nil then Result := O.F else Result := -2;
end;

function Beyond(const A: TBytes; I: Integer): Integer; inline;
begin
  Result := A[I];
end;

function BeyondC(const A: TBytes): Integer; inline;
begin
  Result := A[3];
end;

var
  Failures: Integer;

procedure Check(const What, Got, Expected: string);
begin
  if Got <> Expected then
  begin
    WriteLn(What, ': ', Got, ' instead of ', Expected);
    Inc(Failures);
  end;
end;

procedure Num(const What: string; Got, Expected: Integer);
begin
  Check(What, IntToStr(Got), IntToStr(Expected));
end;

procedure Fails(const What: string; const P: TProc);
begin
  try
    P();
    Check(What, 'no error', 'an error');
  except
    on E: EAccessViolation do;
    on E: ERangeError do;
  end;
end;

var
  I: Integer = 1;
begin
  Check('Hex nil', TObj.Hex(nil), '');
  Check('Hex []', TObj.Hex([]), '');
  Check('Hex cast', TObj.Hex(TBytes(nil)), '');
  Check('Hex', TObj.Hex(TBytes.Create(1, 255)), '01FF');
  Check('Hex [..]', TObj.Hex([2, 254]), '02FE');
  Check('HexVal nil', HexVal(nil), '');
  Check('HexVal []', HexVal([]), '');
  Check('HexVal', HexVal([10]), '0A');
  Num('Sum nil', TBox<string>.Sum(nil), 0);
  Num('Sum []', TBox<Integer>.Sum([]), 0);
  Num('Sum', TBox<Byte>.Sum([1, 2]), 4);
  Num('Fixed nil', Fixed(nil), -1);
  Num('Fixed []', Fixed([]), -1);
  Num('Fixed', Fixed([1, 2, 3]), 3);
  Check('Join nil', Join(nil), '');
  Check('Join []', Join([]), '');
  Check('Join', Join(['a', 'b']), 'aba');
  Num('Wide nil', Wide(nil), 0);
  Num('Wide []', Wide([]), 0);
  Num('Grid nil', Grid(nil, I), 0);
  Num('Grid []', Grid([], I), 0);
  Num('Put nil', Put(nil, I), 0);
  Num('Put []', Put([], I), 0);
  Num('Open []', Open([]), 0);
  Num('Open', Open([1, 2]), 5);
  Num('Chars', Chars(''), 0);
  Num('CharsA', CharsA(''), 0);
  Num('Zero nil', Zero(nil), 0);
  Num('Zero empty', Zero(''), 0);
  Num('PtrArr nil', PtrArr(nil, I), 0);
  Check('Named nil', Named(nil), 'none');
  Num('Call nil', Call(nil), -1);
  Num('Obj nil', Obj(nil), -2);
  { an element there is none of: as with a variable that is nil }
  Fails('Beyond nil', function: Integer begin Result := Beyond(nil, I) end);
  Fails('BeyondC nil', function: Integer begin Result := BeyondC(nil) end);
  Fails('Beyond []', function: Integer begin Result := Beyond([], I) end);
  Fails('BeyondC []', function: Integer begin Result := BeyondC([]) end);
  if Failures = 0 then
    WriteLn('INLINE_EMPTY_ACTUALS_OK');
  Halt(Failures);
end.
