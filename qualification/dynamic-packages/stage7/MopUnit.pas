unit MopUnit;

{$mode delphi}

{ Two things a package's unit did that broke it:
  - a field whose record type (SyncObjs.TLightweightMREW) has a management operator of another
    package: the class's init table refers to the operator, which was not imported, so the
    package did not link;
  - an enum declared inside a class: reading the unit back from its ppu while compiling a
    program on the package crashed the compiler. }

interface

uses
  SyncObjs;

type
  TGuarded = class
  public type
    TKind = (gkNone, gkRead, gkWrite);
  private
    FLock: TLightweightMREW;
    FKind: TKind;
  public
    function Read: Integer;
    property Kind: TKind read FKind;
  end;

implementation

function TGuarded.Read: Integer;
begin
  FLock.BeginRead;
  try
    FKind := gkRead;
    Result := 7;
  finally
    FLock.EndRead;
  end;
end;

end.
