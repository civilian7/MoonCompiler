unit PoolUnit;

{$mode delphi}
{ debug information of the thread variable: it names System's relocation
  routine and key, which are the RTL package's }
{$D+}

interface

type
  TPool = class
  private
    FBase: Integer;
    function Lookup(AIndex: Integer): Integer; overload;
    function Lookup(AIndex: Int64): Integer; overload;
  public
    constructor Create(ABase: Integer);
    function Find(AIndex: Integer): Integer;
  end;

  THolder = record
  private
    FPool: TPool;
    function GetFirst: Integer; inline;
  public
    property Pool: TPool read FPool write FPool;
    property First: Integer read GetFirst;
  end;

threadvar
  Calls: Integer;

implementation

{ not public, not in the interface: only an inlined body names it }
function Shifted(AValue: Integer): Integer; noinline;
begin
  Inc(Calls);
  Result := AValue * 10;
end;

constructor TPool.Create(ABase: Integer);
begin
  FBase := ABase;
end;

{ without the inline directive: inlined automatically, into Find and with it
  into GetFirst, which another package expands }
function TPool.Lookup(AIndex: Integer): Integer;
begin
  Result := Shifted(FBase + AIndex);
end;

function TPool.Lookup(AIndex: Int64): Integer;
begin
  Result := -1;
end;

function TPool.Find(AIndex: Integer): Integer;
begin
  Result := Lookup(AIndex);
end;

function THolder.GetFirst: Integer;
begin
  Result := FPool.Find(1);
end;

end.
