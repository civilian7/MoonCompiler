{ tuple targets in an array that an earlier target replaces, slices that start
  before a string, field values that need temporaries, for-in over an array that
  the body replaces, and an interface list whose building fails }
{$mode unleashed}
program tstability1;
uses SysUtils, Classes, Generics.Collections;

type
  TField = class C: string? = 'q'; D: string? = nil; end;
  TCnt = class(TInterfacedObject)
    class var Live: Integer;
    constructor Create(N: Integer); destructor Destroy; override;
  end;
  TRow = record Cells: TArray<string>; end;

constructor TCnt.Create(N: Integer);
begin
  Inc(Live);
  if N < 0 then raise Exception.Create('bad');
end;

destructor TCnt.Destroy; begin Dec(Live); inherited; end;

procedure Check(Ok: Boolean; const What: string);
begin
  if not Ok then begin WriteLn('FAILED: ', What); Halt(1); end;
end;

function Boom: string; inline;
begin
  raise Exception.Create('boom');
end;

function Pair(N: Integer): (Integer, string); begin Result := (N, 'v' + N.ToString); end;

procedure Tuples;
begin
  var A: TArray<string> := ['p' + IntToStr(1), 'o'];
  var Old := A;
  (A, A[0]) := (['q', 'r'], 'z');
  Check((A[0] = 'q') and (A[1] = 'r') and (Old[0] = 'z'), 'element of the array before');
  A := ['p' + IntToStr(1), 'o'];
  (A, A[1]) := (['q', 'r'], 'z' + A[0]);
  Check((A[0] = 'q') and (A[1] = 'r'), 'only owner');
  var R: TArray<TRow>;
  SetLength(R, 1);
  R[0].Cells := ['a' + IntToStr(1), 'b'];
  (R, R[0].Cells[1]) := (nil, 'z');
  Check(R = nil, 'nested');
  for var K := 0 to 3 do
  begin
    var (U, V) := Pair(K);
  end;
end;

procedure Slices;
begin
  var T := 'abc';
  var I := 2;
  Check(T[I - 4..I] = 'ab', 'start before the string');
  Check(T[^5..^2] = 'ab', 'start counted from the end');
  Check(T[0..2] = 'ab', 'constant start');
  Check(T[I..3] = 'bc', 'inside');
  Check(T[I - 9..I - 5] = '', 'all before the string');
end;

procedure Loops;
begin
  var A: TArray<Integer> := [1, 2, 3];
  var S := '';
  for var X in A do begin S := S + X.ToString; A := [10]; end;
  Check(S = '123', 'replaced in the body');
  A := [1, 2, 3];
  S := '';
  for var X in A do begin S := S + X.ToString; SetLength(A, 1); end;
  Check(S = '123', 'shortened in the body');
  A := [1, 2, 3];
  S := '';
  for var X in A do begin S := S + X.ToString; A[2] := 7; end;
  Check(S = '127', 'an element set in the body');
end;

begin
  Tuples;
  Slices;
  Loops;
  var F := autofree TField.Create;
  Check((F.C = 'q') and (F.D = nil), 'nullable fields');
  var Raised := False;
  try
    var L: TList<IInterface> := [TCnt.Create(1), TCnt.Create(2), TCnt.Create(-1)];
    L.Free;
  except
    Raised := True;
  end;
  Check(Raised and (TCnt.Live = 0), 'interface list');
  Raised := False;
  try
    var S := Boom;
    WriteLn(S);
  except
    Raised := True;
  end;
  Check(Raised, 'inline function that only raises');
end.
