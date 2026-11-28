program helperunits_main;

{ --helper-units=HlpBase: HlpBase's helper is seen here though only HlpMiddle
  is used - its other names are not (TShape is not in scope: the value is
  only reached through MakeShape). }

uses
  HlpMiddle;

begin
  var Shape := MakeShape;
  WriteLn(Shape.Width);
  Shape.Free;
end.
