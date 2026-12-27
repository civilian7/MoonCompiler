program static_field_access;
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

{ Places that go through the fields of a record in order or by offset. }

type
  TPoint3 = record
    X: Integer;
    class var Count: Integer;
    var Y: Integer;
    class var Name: string;
    var Z: Integer;
  end;

  TInner = record
    A, B: Integer;
  end;

  TShared = record
    class var Inner: TInner;
    class var Items: array[0..2] of Integer;
    class property B: Integer read Inner.B write Inner.B;
    class property Item1: Integer read Items[1] write Items[1];
  end;

  TShared<T> = class
    class var Items: array[0..1] of T;
    class property Last: T read Items[1] write Items[1];
    function Swap: T;
  end;

  TBase = record
    P: Integer;
    class var Count: Integer;
    var Q: Integer;
  end;

  TDerived = record
    R: Integer;
    embed TBase;
    property Q2: Integer read Q write Q;
    class property Shared: Integer read Count write Count;
  end;

  { homogeneous aggregates of vectorcall }
  TPlain = record
    X, Y: Double;
  end;
  TStatic = record
    X, Y: Double;
    class var Zero: Double;
  end;
  TMethod2 = record
    X, Y: Double;
    function Sum: Double;
  end;
  TTwo = function(X, Y: Double): Double; vectorcall;

const
  Start: TPoint3 = (X: 1; Y: 2; Z: 3);

function TShared<T>.Swap: T;
begin
  Result := Last;
  Last := Items[0];
end;

function TMethod2.Sum: Double;
begin
  Result := X + Y;
end;

function Make(N: Integer): TPoint3;
begin
  Result.X := N;
  Result.Y := N + 1;
  Result.Z := N + 2;
end;

function AddPlain(V: TPlain): Double; vectorcall;
begin
  Result := V.X + V.Y * 2;
end;

function AddStatic(V: TStatic): Double; vectorcall;
begin
  Result := V.X + V.Y * 2;
end;

function AddMethod(V: TMethod2): Double; vectorcall;
begin
  Result := V.X + V.Y * 2;
end;

begin
  TPoint3.Count := 77;
  var (A, B, C) := Make(10);
  Writeln(A, ' ', B, ' ', C);
  (C, B, A) := Make(20);
  Writeln(A, ' ', B, ' ', C);
  var List: array[0..1] of TPoint3;
  List[0] := Start;
  List[1] := Make(4);
  for var (X, Y, Z) in List do
    Write(X, Y, Z, ' ');
  Writeln(TPoint3.Count);

  TShared.Inner.A := 4;
  TShared.B := 5;
  TShared.B := TShared.B + 1;
  TShared.B += 2;
  TShared.Items[0] := 1;
  TShared.Item1 := 9;
  Writeln(TShared.Inner.A, TShared.Inner.B, TShared.B, ' ', TShared.Items[0], TShared.Items[1], TShared.Item1);
  TShared<string>.Items[0] := 'first';
  TShared<string>.Last := 'last';
  var Shared := TShared<string>.Create;
  Writeln(Shared.Swap, ' ', TShared<string>.Last);
  Shared.Free;

  var D: TDerived;
  D.R := 1;
  D.P := 2;
  D.Q2 := 3;
  TDerived.Shared := 8;
  D.Count := D.Count + 1;
  Writeln(D.R, D.P, D.Q, ' ', TBase.Count, TDerived.Shared, ' ', OffsetOf(TPoint3.Z));

  Writeln(TTwo(@AddPlain)(1, 2):0:1, ' ', TTwo(@AddStatic)(1, 2):0:1, ' ', TTwo(@AddMethod)(1, 2):0:1);
end.
