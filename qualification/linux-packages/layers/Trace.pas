unit Trace;

{ What ran and in which order: the initializations and finalizations of the
  units of the packages write here. }

interface

procedure Note(const AText: string);
function Noted: string;

implementation

uses
  SysUtils;

var
  Log: string;

procedure Note(const AText: string);
begin
  Log := Log + AText + ' ';
end;

function Noted: string;
begin
  Result := Trim(Log);
end;

initialization
  Note('trace');
finalization
  WriteLn('final trace');
end.
