unit unullable1;

{$mode unleashed}

interface

type
  TBase = class
    Age: Integer?;
    function Next(const A: Integer?; out B: string?): Integer?; virtual;
  end;

  THold<T> = class
    FItem: T?;
    function Get: T?;
    procedure Put(const A: T);
    function GetOr(const A: T): T;
    function Same(const A: T?): Boolean;
  end;

var
  Start: Double? = 2.5;

function Twice(A: Integer?): Integer?; inline;
function Opt<T>(const A: T; B: Boolean): T?;

implementation

function TBase.Next(const A: Integer?; out B: string?): Integer?;
begin
  B := nil;
  Result := A + 1;
end;

function THold<T>.Get: T?;
begin
  Result := FItem;
end;

procedure THold<T>.Put(const A: T);
begin
  FItem := A;
end;

function THold<T>.GetOr(const A: T): T;
begin
  if FItem.HasValue then
    Result := FItem.Value
  else
    Result := FItem ?? A;
end;

function THold<T>.Same(const A: T?): Boolean;
begin
  Result := FItem = A;
end;

function Twice(A: Integer?): Integer?;
begin
  Result := A * 2;
end;

function Opt<T>(const A: T; B: Boolean): T?;
begin
  if B then
    Result := A;
end;

end.
