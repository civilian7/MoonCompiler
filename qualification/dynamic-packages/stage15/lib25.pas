{$mode delphiunicode}
library lib25;

{ MainInstance is 0: this System did not start the program, as in Delphi }

uses
  SysUtils, OwnUnit, UseUnit;

procedure ShowIt;
begin
  Show;
end;

exports
  ShowIt name 'Show';

begin
  WriteLn('library ', ExtractFileName(GetModuleName(HInstance)));
end.
