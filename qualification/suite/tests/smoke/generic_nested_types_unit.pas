unit generic_nested_types_unit;
{$mode unleashed}

{ Generic types nested in a generic class, used by another unit (generic_nested_types.pas). }
interface
uses SysUtils;
type
  TOuter<T> = class
  public type
    TNode<K> = record
      Key: K; Value: T;
      function Show: string;
    end;
    TItem = record
      Value: T;
      Next: ^TItem;
    end;
    TEnumer = class
    strict private
      FAt: Integer;
      FList: TArray<T>;
    public
      constructor Create(const AList: TArray<T>);
      function MoveNext: Boolean;
      function GetCurrent: T;
      property Current: T read GetCurrent;
    end;
    TFunc2<R> = reference to function(const A: T): R;
    TList2 = TArray<TNode<string>>;
  private
    FData: TArray<T>;
  public
    procedure Add(const A: T);
    function GetEnumerator: TEnumer;
    function Map<R>(const F: TFunc2<R>): TOuter<R>;
    function Pairs<K>(const F: TFunc2<K>): TArray<TNode<K>>;
    function First<K>(const A: TNode<K>): TNode<K>;
    class function Make<K>(const AKey: K; const AValue: T): TNode<K>; static;
    function All: TList2;
    property Data: TArray<T> read FData;
  end;
implementation
function TOuter<T>.TNode<K>.Show: string;
begin
  Result := 'node' + IntToStr(SizeOf(K)) + ',' + IntToStr(SizeOf(T));
end;
constructor TOuter<T>.TEnumer.Create(const AList: TArray<T>);
begin
  inherited Create; FAt := -1; FList := AList;
end;
function TOuter<T>.TEnumer.MoveNext: Boolean;
begin
  Inc(FAt); Result := FAt < Length(FList);
end;
function TOuter<T>.TEnumer.GetCurrent: T;
begin
  Result := FList[FAt];
end;
procedure TOuter<T>.Add(const A: T);
begin
  SetLength(FData, Length(FData) + 1); FData[High(FData)] := A;
end;
function TOuter<T>.GetEnumerator: TEnumer;
begin
  Result := TEnumer.Create(FData);
end;
function TOuter<T>.Map<R>(const F: TFunc2<R>): TOuter<R>;
var I: Integer;
begin
  Result := TOuter<R>.Create;
  for I := 0 to High(FData) do Result.Add(F(FData[I]));
end;
function TOuter<T>.Pairs<K>(const F: TFunc2<K>): TArray<TNode<K>>;
var I: Integer;
begin
  SetLength(Result, Length(FData));
  for I := 0 to High(FData) do begin Result[I].Key := F(FData[I]); Result[I].Value := FData[I]; end;
end;
function TOuter<T>.First<K>(const A: TNode<K>): TNode<K>;
begin
  Result := A; Result.Value := FData[0];
end;
class function TOuter<T>.Make<K>(const AKey: K; const AValue: T): TNode<K>;
begin
  Result.Key := AKey; Result.Value := AValue;
end;
function TOuter<T>.All: TList2;
begin
  SetLength(Result, 1); Result[0].Key := 'k'; Result[0].Value := FData[0];
end;
end.
