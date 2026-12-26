program LazyNested;

{ The copy of a $LAZYRTTI type's RTTI is written in the middle of the field
  table that refers to it first. Both tables have fields at offset 8 and five
  entries: the record types they are built with must not be mixed up. }

uses
  LazyNestKinds, SysUtils, Rtti;

type
  THolder = class
    First: TNestFormat;
    Two, Three, Four, Five: Byte;
  end;

  TSecond = class
    Head: Integer;
    Inner: TNestInner;
    Format: TNestFormat;
  end;

procedure Show(AInfo: Pointer);
begin
  var Context := TRttiContext.Create;
  var Kind := Context.GetType(AInfo);
  Write(Kind.Name, ':');
  for var Field in Kind.GetFields do
    Write(' ', Field.Name, '@', Field.Offset, ' ', Field.FieldType.Name);
  WriteLn;
end;

begin
  Show(TypeInfo(THolder));
  Show(TypeInfo(TSecond));
  Show(TypeInfo(TNestFormat));
  Show(TypeInfo(TNestInner));
end.
