program host18;

{$mode delphi}
{$modeswitch functionreferences}
{$modeswitch anonymousfunctions}

uses
  SysUtils,
  TypInfo,
  { SpecPkg before UsePkg among the packages, as rtl before vcl: the RTTI is looked for there first }
  SpecUnit,
  UseUnit;

var
  Seen: Integer;
begin
  Seen := 0;
  { UseUnit's specialization: its element's finalization and TypeInfo refer to TProc<TObject>'s RTTI }
  SetLength(ItemProcs, 1);
  ItemProcs[0] :=
    procedure(AItem: TObject)
    begin
      Inc(Seen);
    end;
  ItemProcs[0](nil);
  WriteLn(Items, ' ', Seen, ' ', PTypeInfo(TypeInfo(TProc<TObject>)) <> nil);
  ItemProcs := nil;
  WriteLn('host18 ok');
end.
