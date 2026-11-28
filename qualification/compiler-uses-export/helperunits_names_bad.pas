program helperunits_names_bad;

{ --helper-units brings helpers only: HlpBase's TShape stays out of scope. }

uses
  HlpMiddle;

var
  Shape: TShape;

begin
  Shape := MakeShape;
end.
