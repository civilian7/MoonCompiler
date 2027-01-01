{ iterators: until with variables of the body, inherited in an iterator and in
  a lambda, and Reset }
{$mode unleashed}
program tyield9;
uses SysUtils, Generics.Collections;

type
  TBase = class
    Count: Integer;
    procedure Add(N: Integer); virtual;
    function Sum(N: Integer): Integer; virtual;
  end;
  TDerived = class(TBase)
    procedure Add(N: Integer); override;
    function Sum(N: Integer): Integer; override;
    function Sums: IEnumerable<Integer>;
  end;

procedure Check(Ok: Boolean; const What: string);
begin
  if not Ok then begin WriteLn('FAILED: ', What); Halt(1); end;
end;

procedure TBase.Add(N: Integer); begin Inc(Count, N); end;
function TBase.Sum(N: Integer): Integer; begin Result := Count + N; end;

procedure TDerived.Add(N: Integer);
begin
  var P: TProc := () => inherited Add(N);
  P();
  P := procedure begin inherited Add(1); end;
  P();
end;

function TDerived.Sum(N: Integer): Integer; begin Result := -1; end;

function TDerived.Sums: IEnumerable<Integer>;
begin
  yield inherited Sum(1);
  Inc(Count);
  yield inherited Sum(1);
end;

function Evens: IEnumerable<Integer>;
begin
  var N := 0;
  repeat
    var X := N * 2;
    Inc(N);
    if X = 2 then Continue;
    yield X;
  until X >= 6;
end;

function Nested: IEnumerable<string>;
begin
  var N := 0;
  repeat
    Inc(N);
    var S := N.ToString;
    repeat
      var T := S + 'x';
      yield T;
      S := T;
    until Length(T) > 2;
  until S.StartsWith('2');
end;

function Locals: IEnumerator<string>;
var
  S: string;
  N: Integer;
  A: TArray<Integer>;
begin
  S := S + 'x';
  Inc(N);
  A := A + [N];
  yield S + N.ToString + Length(A).ToString;
end;

begin
  var D := autofree TDerived.Create;
  D.Add(2);
  Check(D.Count = 3, 'inherited in a lambda');
  var R := '';
  for var X in D.Sums do R := R + X.ToString + ' ';
  Check(R = '4 5 ', 'inherited in an iterator: ' + R);
  R := '';
  for var X in Evens do R := R + X.ToString + ' ';
  Check(R = '0 4 6 ', 'until: ' + R);
  R := '';
  for var X in Nested do R := R + X + ' ';
  Check(R = '1x 1xx 2x 2xx ', 'nested until: ' + R);
  var E := Locals;
  for var I := 1 to 3 do
  begin
    Check(E.MoveNext and (E.Current = 'x11'), 'locals after Reset');
    E.Reset;
  end;
end.
