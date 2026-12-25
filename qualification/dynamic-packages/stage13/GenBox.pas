unit GenBox;

{$mode delphi}

{ A generic list over TArray<T> (Generics.Collections' TList<T>), with a nested type. }

interface

type
  TFilter<T> = function(AItem: T): Boolean of object;

  TBox<T> = class
  public
    type
      TPair = record
        First, Last: T;
      end;
  private
    FItems: TArray<T>;
  public
    class var Made: Integer;
  public
    procedure Add(const AItem: T);
    function Count: Integer;
    function Ends: TPair;
    function ToArray: TArray<T>;
    procedure Clear; inline;
  end;

implementation

procedure TBox<T>.Add(const AItem: T);
begin
  SetLength(FItems, Length(FItems) + 1);
  FItems[High(FItems)] := AItem;
  Inc(Made);
end;

function TBox<T>.Count: Integer;
begin
  Result := Length(FItems);
end;

function TBox<T>.Ends: TPair;
begin
  Result.First := FItems[0];
  Result.Last := FItems[High(FItems)];
end;

function TBox<T>.ToArray: TArray<T>;
begin
  Result := Copy(FItems);
end;

procedure TBox<T>.Clear;
begin
  SetLength(FItems, 0);
end;

end.
