program tnullable1;

{ Integer?: assignment, nil, comparison, arithmetic, `??`, `??=`, `?.` }

{$mode unleashed}

procedure Check(Ok: Boolean; Nr: Integer);
begin
  if not Ok then
  begin
    WriteLn('failed ', Nr);
    Halt(1);
  end;
end;

type
  TAbc = set of (aA, aB, aC);
  { a class variable of the type itself }
  TSelf = record
    X: Integer;
    class var Zero: TSelf;
  end;
  TPoint3 = record X, Y, Z: Integer; end;
  TOrder = class
    Total: Integer;
    Discount: Double?;
    Note: string?;
  end;

const
  Five: Integer? = 5;
  None: Integer? = nil;
  Names: array[0..1] of string? = ('a', nil);

var
  Global: Integer?;

procedure Defaults(A, B: Integer?; Nr: Integer; C: Integer? = nil; D: Integer? = 7);
begin
  Check((A = C) and (B = D), Nr);
end;

procedure Over(A: Integer; Expected: Integer); overload;
begin
  Check(Expected = 1, 60);
end;

procedure Over(A: Integer?; Expected: Integer); overload;
begin
  Check(Expected = 2, 61);
end;

procedure Dirty;
var
  A: array[0..255] of Byte;
begin
  FillChar(A, SizeOf(A), 255);
  Check(A[7] = 255, 1);
end;

procedure Test;
var
  A, B: Integer?;
  D: Double?;
  T: string?;
  F: Boolean?;
  P: TPoint3?;
  R: record X: Integer?; L: array[0..2] of Integer?; end;
begin
  Check((A = nil) and not A.HasValue and (B = nil) and (T = nil), 2);
  Check((R.X = nil) and (R.L[2] = nil), 3);
  Check(Global = nil, 4);
  A := 5;
  B := A + 1;
  Check((A <> nil) and A.HasValue and (A.Value = 5) and (B = 6), 5);
  Check((A * B - 2 = 28) and (A + Global = nil) and (-A = -5) and (A div 2 = 2) and
    (A mod 3 = 2) and (A shl 2 = 20) and (1 + A = 6) and ((A / 2).Value = 2.5), 6);
  Check((A < B) and (B >= A) and not(Global < 5) and not(Global > 5) and not(Global >= Global), 7);
  Check((Global = None) and (5 <> Global) and (nil = Global) and (A <> B), 8);
  Check((A ?? 0 = 5) and (Global ?? -1 = -1) and ((Global ?? A) = 5), 9);
  Check((A.GetValueOrDefault = 5) and (Global.GetValueOrDefault = 0) and
    (Global.GetValueOrDefault(9) = 9), 10);
  Global ??= 3;
  Global ??= 4;
  Check(Global = 3, 11);
  Global := nil;
  Check(Global = nil, 12);
  A += 2;
  Check(A = 7, 13);
  D := A;
  Check(D = 7.0, 14);
  T := 'x';
  T := T + 'y';
  Check(T = 'xy', 15);
  T := nil;
  Check((T + 'y' = nil) and (T ?? '-' = '-'), 16);
  { three-valued logic }
  Check(((F and False) = False) and ((F or True) = True) and ((F and True) = nil) and
    ((not F) = nil), 17);
  F := True;
  Check(((not F) = False) and ((F xor True) = False), 18);
  var Q: TPoint3;
  Q.X := 1; Q.Y := 2; Q.Z := 3;
  Check(P?.Y = 0, 19);
  P := Q;
  Check((P?.Y = 2) and (P.Value.Z = 3), 20);
  { a chain that is cut short is nil, not 0 }
  var O: TOrder := nil;
  A := O?.Total;
  D := O?.Discount;
  Check((A = nil) and (D = nil), 21);
  O := TOrder.Create;
  A := O?.Total;
  Check((A = 0) and (O.Discount ?? 1.5 = 1.5) and (O.Note = nil), 22);
  O.Free;
  Check((Five = 5) and (None = nil) and (Names[0] = 'a') and (Names[1] = nil), 23);
  Defaults(nil, 7, 24);
  Defaults(1, 7, 25, 1);
  Defaults(1, nil, 26, 1, nil);
  Over(1, 1);
  Over(Five, 2);
  for var I := 1 to 3 do
  begin
    var L: Integer?;
    Check(L = nil, 27);
    L := I;
  end;
  { nil beside a value }
  for var I := 0 to 1 do
  begin
    var V := if I = 0 then nil else 300;
    Check((V = nil) = (I = 0), 28);
    Check(V ?? 1 = (if I = 0 then 1 else 300), 29);
    Check(SizeOf(V) = SizeOf(Integer?), 30);
  end;
  Check((Five in [1, 5]) and not (Five in [1]) and not (None in [0, 1]), 33);
  var S: TAbc? := [aA, aC];
  Check((S = [aA, aC]) and (aC in S.Value) and (S <> [aA]), 34);
  Check((Integer(Five) = 5) and (Int64?(Five) = 5), 31);
  Check((match Five of nil: 1; 5: 2; else 3) = 2, 32);
end;

begin
  Dirty;
  TSelf.Zero.X := 1;
  Test;
end.
