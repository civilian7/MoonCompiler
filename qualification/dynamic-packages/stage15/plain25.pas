{$mode delphiunicode}
program plain25;

{ host25 without packages }

uses
  SysUtils,
  System.Extra,
  OwnUnit,
  UseUnit;

begin
  WriteLn('program ', SysInit.HInstance = MainInstance);
  Show;
end.
