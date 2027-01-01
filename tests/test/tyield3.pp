{ iterators of another unit: generic, inline, virtual, behind an interface }
{$mode unleashed}
program tyield3;
uses
  SysUtils, ucapture, uyield;

type
  TMore = class(TSource)
  protected
    function Items: IEnumerable<Integer>; override;
  end;

function TMore.Items: IEnumerable<Integer>;
begin
  for var X in inherited Items do
    yield X * 100;
  yield 3;
end;

begin
  StartCapture;
  for var X in TSeq<Integer>.Filter(Numbers(6), X => X mod 2 = 0) do
    Write(X, ' ');
  for var P in Pairs<string>(['a', 'b', 'c']) do
    Write(P[0], P[1], ' ');
  var S: ISource := TMore.Create;
  for var X in S.Items do
    Write(X, ' ');
  { two readers of one sequence }
  var Seq := Numbers(3);
  var A := Seq.GetEnumerator;
  var B := Seq.GetEnumerator;
  A.MoveNext; A.MoveNext; B.MoveNext;
  Write(A.Current, B.Current, A.MoveNext, A.Current, A.MoveNext, A.MoveNext, B.Current);
  WriteLn;
  CheckCapture('2 4 6 ab ac bc 100 200 3 21TRUE3FALSEFALSE1'#10);
end.
