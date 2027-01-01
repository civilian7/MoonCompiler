{$mode unleashed}
unit uyield;

interface

uses
  SysUtils;

type
  ISource = interface
    ['{5B7C2A10-3D5E-4B36-9F43-0A2D0E5B8C11}']
    function Items: IEnumerable<Integer>;
  end;
  TSource = class(TInterfacedObject, ISource)
  protected
    FOpen: string;
    function Items: IEnumerable<Integer>; virtual;
  end;
  TSeq<T> = class
    class function Filter(Source: IEnumerable<T>; Test: TFunc<T, Boolean>): IEnumerable<T>; static;
  end;

function Numbers(N: Integer): IEnumerable<Integer>; inline;
function Pairs<T>(const A: TArray<T>): IEnumerable<TArray<T>>;

implementation

function TSource.Items: IEnumerable<Integer>;
begin
  yield 1;
  yield 2;
end;

class function TSeq<T>.Filter(Source: IEnumerable<T>; Test: TFunc<T, Boolean>): IEnumerable<T>;
begin
  for var X in Source do
    if Test(X) then
      yield X;
end;

function Numbers(N: Integer): IEnumerable<Integer>;
begin
  for var I := 1 to N do
    yield I;
end;

function Pairs<T>(const A: TArray<T>): IEnumerable<TArray<T>>;
begin
  for var I := 0 to High(A) do
    for var J := I + 1 to High(A) do
      yield [A[I], A[J]];
end;

end.
