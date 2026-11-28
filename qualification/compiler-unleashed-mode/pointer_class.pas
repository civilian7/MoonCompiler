program pointer_class;

{ Delphi's type compatibility in unleashed: an untyped pointer (TList's
  items) compared with and assigned to a class reference, a dynamic array
  passed where a Pointer is expected. }
{$mode unleashed}

uses
  Classes;

type
  TItem = class
  end;

function FirstByte(P: Pointer): Byte;
begin
  Result := PByte(P)^;
end;

begin
  var List := TList.Create;
  var Item := TItem.Create;
  List.Add(Item);
  var Back: TItem := List[0];
  var Bytes: TBytes := [7, 8];
  WriteLn(List[0] = Item, ' ', Back = Item, ' ', FirstByte(Bytes));
  Item.Free;
  List.Free;
end.
