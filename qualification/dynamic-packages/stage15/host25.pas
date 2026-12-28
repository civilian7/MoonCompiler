{$mode delphiunicode}
program host25;

{ linked with the packages; plain25 is the same program without them }

uses
  SysUtils,
  OwnUnit,
  UseUnit;

begin
  WriteLn('program ', HInstance = MainInstance);
  Show;
end.
