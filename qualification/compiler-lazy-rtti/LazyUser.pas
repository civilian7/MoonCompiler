unit LazyUser;

interface

uses
  LazyKinds;

type
  TLazyHolder = record
    Point: TLazyPoint;
    Tag: Integer;
  end;

function Describe: string;

implementation

{ a type's name in its RTTI: kind byte, then a short string }
function TypeName(AInfo: Pointer): string;
begin
  Result := string(PShortString(PByte(AInfo) + 1)^);
end;

function Describe: string;
var
  Named: TLazyNamed;
begin
  Named.Name := 'managed';
  Named.Color := lcBlue;
  Result := TypeName(TypeInfo(TLazyPoint)) + ' ' + TypeName(TypeInfo(TLazyHolder)) + ' ' + TypeName(TypeInfo(TLazyColor)) +
    ' ' + Named.Name;
end;

end.
