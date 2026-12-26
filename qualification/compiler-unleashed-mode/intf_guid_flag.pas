program intf_guid_flag;
{ ifHasGuid says that an interface declares a GUID. It was set for every
  interface, with a GUID of zeros. }
{$mode unleashed}
uses SysUtils, TypInfo;
type
  INone = interface procedure X; end;
  IOwn = interface ['{12345678-1234-1234-1234-123456789012}'] end;
  IKid = interface(IOwn) end;
  TRef = reference to procedure;
  IGen<T> = interface end;
  IGenOwn<T> = interface ['{12345678-1234-1234-1234-123456789013}'] end;

procedure Show(const AName: string; AInfo: PTypeInfo);
begin
  WriteLn(AName, ' ', ifHasGuid in GetTypeData(AInfo)^.IntfFlags);
end;

begin
  Show('INone', TypeInfo(INone));
  Show('IOwn', TypeInfo(IOwn));
  Show('IKid', TypeInfo(IKid));
  Show('TRef', TypeInfo(TRef));
  Show('IGen', TypeInfo(IGen<Integer>));
  Show('IGenOwn', TypeInfo(IGenOwn<Integer>));
  Show('IInterface', TypeInfo(IInterface));
end.
