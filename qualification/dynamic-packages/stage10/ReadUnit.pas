unit ReadUnit;

{$mode delphi}

interface

function ReadFirst: Integer;

implementation

uses
  PoolUnit;

function ReadFirst: Integer;
var
  Holder: THolder;
begin
  Holder.Pool := TPool.Create(3);
  Result := Holder.First;
  Holder.Pool.Free;
end;

end.
