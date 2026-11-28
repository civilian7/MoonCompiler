program set_byte_cast;

{ Byte(Font.Style): Delphi's small sets are one byte, FPC's four; an explicit
  cast between a set and an integer of another size converts the value. }
{$mode unleashed}

uses
  System.UITypes;

begin
  var Styles: TFontStyles := [fsBold, fsUnderline];
  var Value := Byte(Styles);
  var Back := TFontStyles(Byte(5));
  WriteLn(Value, ' ', fsBold in Back, ' ', fsItalic in Back, ' ', fsUnderline in Back);
end.
