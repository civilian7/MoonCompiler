unit QuietUnit;

{$mode delphi}
{$modeswitch unicodestrings}

{ no initialization part and no resourcestring of its own }

interface

function QuietText: string;

implementation

uses
  TextUnit;

const
  Hidden: WideString = 'hidden';
  Copied: string = SSecond;

function QuietText: string;
begin
  Result := string(Hidden) + ' ' + Copied;
end;

end.
