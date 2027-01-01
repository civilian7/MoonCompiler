{$mode unleashed}
{$modeswitch classicprocvars}
{ `X is T var V`, and types, comparisons, guards and whole enumerations in match }
program tpattern1;

uses
  SysUtils, Classes;

type
  TShape = class
    Size: Integer;
    constructor Create(ASize: Integer);
  end;
  TCircle = class(TShape)
    function Radius: Integer;
  end;
  TSquare = class(TShape)
  end;
  IArea = interface
    ['{4D0E0B0B-35C5-4C55-9B6C-7B9B9B5B1E01}']
    function Area: Integer;
  end;
  TField = class(TInterfacedObject, IArea)
    function Area: Integer;
  end;
  TColor = (clRed, clGreen, clBlue);
  TWarm = clRed..clGreen;

  TBox<T: class> = class
    class function Find(AValue: TObject): Integer;
  end;

var
  Calls: Integer;

procedure Check(ACode: Integer; AOk: Boolean);
begin
  if not AOk then
  begin
    WriteLn('failed ', ACode);
    Halt(ACode);
  end;
end;

constructor TShape.Create(ASize: Integer);
begin
  Size := ASize;
end;

function TCircle.Radius: Integer;
begin
  Result := Size div 2;
end;

function TField.Area: Integer;
begin
  Result := 12;
end;

class function TBox<T>.Find(AValue: TObject): Integer;
begin
  if AValue is T var Found then
    Result := Found.ClassName.Length
  else
    Result := -1;
end;

function Give(AValue: TObject): TObject;
begin
  Inc(Calls);
  Result := AValue;
end;

function Score(AValue: Integer): Integer;
begin
  Inc(Calls);
  Result := AValue;
end;

function Good(AValue: TObject): Boolean;
begin
  Result := (AValue is TCircle var C) and (C.Radius > 2);
end;

procedure IsVar(A, B, N: TObject);
begin
  if A is TCircle var C then
    Check(1, C.Radius = 5)
  else
    Halt(1);
  { the same name in the next statement and in an else }
  if B is TCircle var C then
    Halt(2)
  else if B is TSquare var C then
    Check(2, C.Size = 3)
  else
    Halt(3);
  if N is TCircle var C then
    Halt(4)
  else
    Check(5, C = nil);
  if (A is TCircle var C) and (C.Radius = 5) and (B is TSquare var S) and (S.Size = 3) then
    Inc(Calls);
  Calls := 0;
  if Give(A) is TCircle var C then
    Check(6, Calls = 1);
  { a test that is not reached leaves nil }
  if (A is TCircle var C) or (B is TSquare var S) then
    Check(7, (C <> nil) and (S = nil));
  Check(8, Good(A) and not Good(B) and not Good(N));
  var Ok := A is TCircle var Kept;
  Check(9, Ok and (Kept = A));
  var Text := if B is TSquare var S then IntToStr(S.Size) else '-';
  Check(10, Text = '3');
  while A is TCircle var C do
  begin
    Check(11, C.Size = 10);
    A := nil;
  end;
  Check(12, TBox<TCircle>.Find(B) = -1);
  Check(13, TBox<TSquare>.Find(B) = 7);
end;

procedure IntfVar;
var
  Obj: TObject;
  Unk: IInterface;
begin
  Obj := TField.Create;
  if Obj is IArea var A then
    Check(20, A.Area = 12)
  else
    Halt(20);
  Unk := TField.Create;
  if Unk is IArea var A then
    Check(21, A.Area = 12)
  else
    Halt(21);
  if Unk is TField var F then
    Check(22, F.Area = 12)
  else
    Halt(22);
end;

function Kind(AValue: TObject): string;
begin
  Result := match AValue of
    nil: 'nil';
    TCircle var C when C.Size > 8: 'big circle ' + IntToStr(C.Radius);
    TCircle: 'circle';
    TSquare var S: 'square ' + IntToStr(S.Size);
    else AValue.ClassName;
end;

function Grade(AValue: Integer): string;
begin
  Result := match AValue of
    >= 90: 'A';
    >= 80: 'B';
    < 0, > 1000: 'X';
    50..59 when Odd(AValue): 'odd';
    _ when AValue = 42: 'answer';
    _: 'C';
  end;
end;

function ColorName(AColor: TColor): string;
begin
  Result := match AColor of
    clRed: 'red';
    clGreen, clBlue: 'cold';
  end;
end;

function WarmName(AColor: TWarm): string;
begin
  Result := match AColor of
    clRed: 'red';
    clGreen: 'green';
  end;
end;

procedure Matches;
var
  A, B, D: TShape;
  Hits: Integer;
begin
  A := TCircle.Create(10);
  B := TCircle.Create(4);
  D := TSquare.Create(3);
  Check(30, Kind(nil) = 'nil');
  Check(31, Kind(A) = 'big circle 5');
  Check(32, Kind(B) = 'circle');
  Check(33, Kind(D) = 'square 3');
  Check(34, Grade(95) + Grade(80) + Grade(-1) + Grade(51) + Grade(52) + Grade(42) = 'ABXoddCanswer');
  Check(35, ColorName(clBlue) + WarmName(clGreen) = 'coldgreen');
  Check(36, (match A = B of True: 1; False: 2; end) = 2);
  { the subject is evaluated once }
  Calls := 0;
  match Score(7) of
    1: Halt(37);
    2, 3: Halt(37);
    >= 7: Inc(Calls, 10);
  end;
  Check(38, Calls = 11);
  Calls := 0;
  Check(39, (match Score(2) of 1: 'a'; 2: 'b'; _: 'c'; end) = 'b');
  Check(40, Calls = 1);
  Hits := 0;
  for var Shape in [A, B, D] do
    match Shape of
      TSquare var S:
        begin
          Inc(Hits, S.Size);
          Continue;
        end;
      TCircle var C when C.Radius = 5: Inc(Hits, 100);
    end;
  Check(41, Hits = 103);
  Hits := 0;
  match all Give(A) of
    TShape var S: Inc(Hits, S.Size);
    TCircle var C: Inc(Hits, C.Radius);
    TSquare: Halt(42);
  end;
  Check(42, Hits = 15);
  for var I := 1 to 3 do
    match 'x' + IntToStr(I) of
      'x2': Break;
      'x3': Halt(43);
    end;
  Hits := 7;
  try
    ColorName(TColor(Hits));
    Halt(44);
  except
    on ERangeError do ;
  end;
  IsVar(A, D, nil);
  A.Free;
  B.Free;
  D.Free;
end;

begin
  Matches;
  IntfVar;
end.
