program delphi_packing;

{ unleashed packs enums and sets as Delphi does: the bytes they need.
  System.UITypes' TFontStyles is one byte, as in Delphi (code asserts it and
  casts it to Byte). }
{$mode unleashed}

uses
  System.UITypes;

type
  TSmall = (sA, sB, sC);
  TSmallSet = set of TSmall;
  TWide = 0..300;

begin
  var Styles: TFontStyles := [fsBold, fsItalic];
  WriteLn(SizeOf(TSmall), ' ', SizeOf(TSmallSet), ' ', SizeOf(TFontStyles), ' ', Byte(Styles), ' ', SizeOf(TWide));
end.
