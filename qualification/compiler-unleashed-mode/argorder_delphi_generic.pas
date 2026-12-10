unit argorder_delphi_generic;

{ A Delphi-mode generic written for FPC's order: Store(Found, Find(Found)) needs Find to run first
  (FPC's Generics.Collections: DoAdd(AKey, AValue, LHash, Find(AKey, LHash))). }
{$mode delphi}

interface

type
  TFinder<T> = class
    function Find(out AHash: Integer): Integer;
    function Store(AHash, AIndex: Integer): Integer;
    function Run: Integer;
  end;

implementation

function TFinder<T>.Find(out AHash: Integer): Integer;
begin
  AHash := 7;
  Result := 1;
end;

function TFinder<T>.Store(AHash, AIndex: Integer): Integer;
begin
  Result := AHash * 10 + AIndex;
end;

function TFinder<T>.Run: Integer;
var
  Hash: Integer;
begin
  Hash := 0;
  Result := Store(Hash, Find(Hash));
end;

end.
