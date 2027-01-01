{ an exception in with (...) or [..] frees the new object }
{$mode unleashed}
program tcsharp7;
uses ucapture, SysUtils, Classes, Generics.Collections;
type
  TItem = class
    V: Integer;
    constructor Create(A: Integer);
    destructor Destroy; override;
    procedure Bad;
    procedure SetW(A: Integer);
    property W: Integer write SetW;
  end;
var Live: Integer;
constructor TItem.Create(A: Integer);
begin
  Inc(Live); V := A;
  if A < 0 then raise Exception.Create('ctor');
end;
destructor TItem.Destroy; begin Dec(Live); inherited; end;
procedure TItem.Bad => raise Exception.Create('bad');
procedure TItem.SetW(A: Integer) => if A < 0 then raise Exception.Create('setw');
function Two(A, B: TItem): Integer; begin Result := A.V + B.V; A.Free; B.Free; end;
function Fail: Integer => raise Exception.Create('fail');
procedure Try1(const N: string; P: TProc);
begin
  try P; Write('no exception ') except on E: Exception do Write(E.Message, ' ') end;
  Writeln(N, ' ', Live);
end;
procedure Direct;
begin
  var S := 'x'; 
  for var I := 1 to 3 do
    try
      S += I.ToString;
      var A := TItem.Create(I) with (V := I * 2, W := I = 3 ? -1 : 1);
      S += A.V.ToString; A.Free;
    except on E: Exception do S += E.Message end;
  Writeln(S, ' ', Live);
end;
type TC = class of TItem;
begin
  StartCapture;
  Try1('call', () => { var A := TItem.Create(1) with (V := 2, Bad); A.Free; });
  Try1('property', () => { var A := TItem.Create(1) with (W := -1); A.Free; });
  Try1('value', () => { var A := TItem.Create(1) with (V := Fail); A.Free; });
  Try1('ctor', () => { var A := TItem.Create(-1) with (V := 1); A.Free; });
  Try1('good', () => { var A := TItem.Create(1) with (V := 1); A.Free; });
  Try1('autofree', () => { var A := autofree TItem.Create(1) with (V := 1, W := -1); });
  Try1('class ref', () => { var C: TC := TItem; var A := C.Create(1) with (W := -1); A.Free; });
  Try1('argument', () => { Writeln(Two(TItem.Create(1) with (V := 5), TItem.Create(2) with (V := 6))); });
  Try1('nested', () => { var A := TItem.Create(1) with (V := (TItem.Create(2) with (W := -1)).V); A.Free; });
  Try1('chained', () => { var A := TItem.Create(1) with (V := 1) with (W := -1); A.Free; });
  Try1('bracket', () => { var A := (TItem.Create(1)) with (W := -1); A.Free; });
  Try1('list', () => { var L: TList<Integer> := [1, Fail]; L.Free; });
  Try1('owning list', () => { var L: TObjectList<TItem> := [TItem.Create(1), TItem.Create(2), TItem.Create(-1)]; L.Free; });
  Try1('owning list, good', () => { var L: TObjectList<TItem> := [TItem.Create(1), TItem.Create(2)]; Write(L.Count, ' '); L.Free; });
  Try1('dictionary', () => { var D: TDictionary<string, Integer> := ['a': 1, 'a': 2]; D.Free; });
  Try1('lists', () => { var L: TObjectList<TList<Integer> > := [[1], [2, Fail]]; L.Free; });
  Try1('existing', () => { var A := TItem.Create(1); try A with (W := -1) finally A.Free end; });
  Direct;
  CheckCapture(
    'bad call 0'#10 +
    'setw property 0'#10 +
    'fail value 0'#10 +
    'ctor ctor 0'#10 +
    'no exception good 0'#10 +
    'setw autofree 0'#10 +
    'setw class ref 0'#10 +
    '11'#10 +
    'no exception argument 0'#10 +
    'setw nested 0'#10 +
    'setw chained 0'#10 +
    'setw bracket 0'#10 +
    'fail list 0'#10 +
    'ctor owning list 0'#10 +
    '2 no exception owning list, good 0'#10 +
    'Duplicates not allowed in dictionary dictionary 0'#10 +
    'fail lists 0'#10 +
    'setw existing 0'#10 +
    'x12243setw 0'#10);
end.
