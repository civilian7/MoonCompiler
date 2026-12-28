unit BadSecond;

{$mode delphi}

interface

implementation

uses
  Api, BadFirst;

initialization
  raise EPlugin.Create('cannot start');
end.
