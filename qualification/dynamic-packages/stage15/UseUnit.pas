{$mode delphiunicode}
unit UseUnit;

{ Another package (or the same image) that calls OwnUnit. }

interface

uses
  OwnUnit;

type
  TUse = class
  end;

procedure Show;

implementation

uses
  SysUtils;

function Name(H: TModule): string;
begin
  if H = 0 then
    Result := '0'
  else
    Result := ExtractFileName(GetModuleName(H));
end;

procedure Show;
var
  Kept: TModule;
begin
  WriteLn('own ', Name(OwnUnit.Handle), ' sysinit ', Name(SysInitHandle), ' init ', Name(AtInit), ' thread ',
    Name(InThread), ' asm ', Name(ByAsm), ' const ', Name(AddressConst^), ' class ', Name(FindClassHInstance(TOwn)));
  WriteLn('resource ', HasResource, ' main ', Name(Main));
  WriteLn('use ', Name(HInstance), ' inline ', Name(HandleInline), ' record ', Name(TRec.Handle), ' address ',
    Name(FindHInstance(AddressInline)), ' generic ', Name(TGeneric<TUse>.Handle), ' ', Name(TGeneric<TUse>.HandleInline));
  Kept := OwnUnit.Handle;
  Change($1234);
  WriteLn('changed ', OwnUnit.Handle = $1234, ' use ', HInstance = $1234, ' main ', Name(Main));
  Change(Kept);
end;

initialization
  WriteLn('init ', Name(HInstance), ' main ', Name(MainInstance));

finalization
  WriteLn('final ', Name(HInstance));

end.
