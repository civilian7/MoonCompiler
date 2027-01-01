{ iterator functions }
{$mode unleashed}
program tyield1;
uses ucapture, SysUtils, Classes, Generics.Collections;

type
  TNode = class
    Value: Integer;
    Left, Right: TNode;
    constructor Create(V: Integer; L, R: TNode);
    destructor Destroy; override;
    function InOrder: IEnumerable<Integer>;
  end;
  TBox<T> = class
    Items: TArray<T>;
    function Twice: IEnumerable<T>;
  end;
  TSpan = record
    First, Last: Integer;
    function Each: IEnumerable<Integer>;
  end;

constructor TNode.Create(V: Integer; L, R: TNode);
begin
  Value := V; Left := L; Right := R;
end;

destructor TNode.Destroy;
begin
  Left.Free; Right.Free;
  inherited;
end;

function TNode.InOrder: IEnumerable<Integer>;
begin
  if Left <> nil then
    for var X in Left.InOrder do
      yield X;
  yield Value;
  if Right <> nil then
    for var X in Right.InOrder do
      yield X;
end;

function TBox<T>.Twice: IEnumerable<T>;
begin
  for var X in Items do
  begin
    yield X;
    yield X;
  end;
end;

function TSpan.Each: IEnumerable<Integer>;
begin
  for var I := First to Last do
    yield I;
end;

function Count(N: Integer): IEnumerable<Integer>;
begin
  while N > 0 do
  begin
    yield N;
    Dec(N);
  end;
end;

function Fib: IEnumerable<Int64>;
var
  A, B: Int64;
begin
  A := 0; B := 1;
  while True do
  begin
    yield A;
    (A, B) := (B, A + B);
  end;
end;

function Words(const S: string): IEnumerable<string>;
begin
  var W := '';
  for var C in S do
    if C = ' ' then
    begin
      if W <> '' then yield W;
      W := '';
    end
    else
      W := W + C;
  if W <> '' then yield W;
end;

function Cleanup(const Name: string; Stop: Integer): IEnumerable<string>;
begin
  var L := TStringList.Create;
  try
    L.Add(Name + '1'); L.Add(Name + '2'); L.Add(Name + '3');
    for var I := 0 to L.Count - 1 do
    begin
      if I = Stop then Exit;
      try
        if I = 1 then Continue;
        yield L[I];
      finally
        WriteLn('  inner ', I);
      end;
    end;
  finally
    L.Free;
    WriteLn('  closed ', Name);
  end;
end;

function FromList(L: TList<Integer>): IEnumerable<Integer>;
begin
  for var X in L do
  begin
    if X = 99 then raise Exception.Create('99');
    yield X * 10;
  end;
end;

function Where(Source: IEnumerable<Integer>; Test: TFunc<Integer, Boolean>): IEnumerable<Integer>;
begin
  for var X in Source do
    if Test(X) then yield X;
end;

function Scaled(Factor: Integer): IEnumerable<Integer>;
begin
  var Calls := 0;
  var F: TFunc<Integer, Integer> := function(X: Integer): Integer begin Inc(Calls); Result := X * Factor; end;
  for var I := 1 to 3 do
    yield F(I);
  yield Calls;
end;

function Kinds(X: Integer): IEnumerable<string>;
begin
  case X of
    1: begin yield 'one'; yield 'uno'; end;
    2: yield 'two';
  else
    yield 'many';
  end;
  repeat
    yield X.ToString;
    Dec(X);
  until X < 0;
end;

function Steps: IEnumerator<Integer>;
begin
  for var I := 10 downto 1 step 4 do yield I;
end;

function NoYield: IEnumerable<Integer>;
begin
  try
    Result := Count(2);
  finally
    WriteLn('no yield');
  end;
end;

procedure Show(const Title: string; E: IEnumerable<Integer>);
begin
  Write(Title, ':');
  for var X in E do Write(' ', X);
  WriteLn;
end;

begin
  StartCapture;
  var Tree := TNode.Create(4, TNode.Create(2, TNode.Create(1, nil, nil), TNode.Create(3, nil, nil)), TNode.Create(5, nil, nil));
  Show('tree', Tree.InOrder);
  Tree.Free;
  var C := Count(3);
  Show('count', C);
  Show('again', C);
  for var F in Fib do
  begin
    if F > 50 then Break;
    Write(F, ' ');
  end;
  WriteLn;
  for var W in Words('the  quick fox') do Write('<', W, '>');
  WriteLn;
  for var S in Cleanup('a', -1) do WriteLn(S);
  for var S in Cleanup('b', 2) do WriteLn(S);
  for var S in Cleanup('c', -1) do begin WriteLn(S); Break; end;
  var L: TList<Integer> := [1, 2, 99, 3];
  try
    Show('list', FromList(L));
  except
    on E: Exception do WriteLn(' raised ', E.Message);
  end;
  L.Free;
  Show('where', Where(Count(9), X => X mod 3 = 0));
  Show('scaled', Scaled(7));
  for var K := 1 to 3 do
  begin
    for var S in Kinds(K) do Write(S, ' ');
    WriteLn;
  end;
  var E := Steps;
  while E.MoveNext do Write(E.Current, ' ');
  E.Reset;
  while E.MoveNext do Write(E.Current, ' ');
  WriteLn;
  Show('no', NoYield);
  var B := TBox<string>.Create;
  B.Items := ['x', 'y'];
  for var S in B.Twice do Write(S);
  B.Free;
  WriteLn;
  var Sp: TSpan;
  Sp.First := 5; Sp.Last := 8;
  var Each := Sp.Each;
  Sp.First := 100;
  Show('span', Each);
  CheckCapture(
    'tree: 1 2 3 4 5'#10 +
    'count: 3 2 1'#10 +
    'again: 3 2 1'#10 +
    '0 1 1 2 3 5 8 13 21 34 '#10 +
    '<the><quick><fox>'#10 +
    'a1'#10 +
    '  inner 0'#10 +
    '  inner 1'#10 +
    'a3'#10 +
    '  inner 2'#10 +
    '  closed a'#10 +
    'b1'#10 +
    '  inner 0'#10 +
    '  inner 1'#10 +
    '  closed b'#10 +
    'c1'#10 +
    '  inner 0'#10 +
    '  closed c'#10 +
    'list: 10 20 raised 99'#10 +
    'where: 9 6 3'#10 +
    'scaled: 7 14 21 3'#10 +
    'one uno 1 0 '#10 +
    'two 2 1 0 '#10 +
    'many 3 2 1 0 '#10 +
    '10 6 2 10 6 2 '#10 +
    'no yield'#10 +
    'no: 2 1'#10 +
    'xxyy'#10 +
    'span: 5 6 7 8'#10);
end.
