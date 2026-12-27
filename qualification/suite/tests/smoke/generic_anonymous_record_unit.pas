unit generic_anonymous_record_unit;
{$mode delphi}

{ Anonymous records in a generic, as array elements and in its methods. }

interface

type
  TOuter<T> = class
  public type
    TBuckets = array of record
      Key: string;
      Value: T;
    end;
    TGrid = array[0..1, 0..2] of record
      Cell: T;
    end;
    TNested = array of array[0..1] of record
      Items: array of record
        Deep: T;
      end;
    end;
  public
    Buckets: TBuckets;
    Grid: TGrid;
    Nested: TNested;
    Direct: array[0..3] of record
      Name: string;
      Data: T;
      Inner: record
        Last: T;
      end;
    end;
    class var Shared: array of record Value: T; end;
    function Fill(const AValue: T): T;
    function Named(const AValue: T): T;
    function Local(const AValue: T): T;
  end;
  TRec<T> = record
    Slots: array[0..1] of record
      Slot: T;
    end;
  end;

implementation

function TOuter<T>.Fill(const AValue: T): T;
begin
  SetLength(Buckets, 2);
  Buckets[1].Key := 'key';
  Buckets[1].Value := AValue;
  Grid[1, 2].Cell := Buckets[1].Value;
  SetLength(Nested, 1);
  SetLength(Nested[0][1].Items, 3);
  Nested[0][1].Items[2].Deep := Grid[1, 2].Cell;
  Direct[3].Name := 'direct';
  Direct[3].Data := Nested[0][1].Items[2].Deep;
  Direct[3].Inner.Last := Direct[3].Data;
  SetLength(Shared, 1);
  Shared[0].Value := Direct[3].Inner.Last;
  Result := Shared[0].Value;
end;

function TOuter<T>.Local(const AValue: T): T;
var
  Found: array of record
    Item: T;
    More: array[0..1] of record
      Item: T;
    end;
  end;
begin
  SetLength(Found, 2);
  Found[1].Item := AValue;
  Found[0].More[1].Item := Found[1].Item;
  Result := Found[0].More[1].Item;
end;

{ a type of the method's own sees the type parameter, and so does a nested routine's }
function TOuter<T>.Named(const AValue: T): T;
type
  TKept = record
    Item: T;
  end;
var
  Kept: TKept;

  procedure Keep;
  var
    Deep: array[0..1] of record
      Item: T;
    end;
  begin
    Deep[1].Item := AValue;
    Kept.Item := Deep[1].Item;
  end;

begin
  Keep;
  Result := Kept.Item;
end;

end.
