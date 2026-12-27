unit LateQuiet;

{$mode delphi}
{$modeswitch unicodestrings}

interface

function LateQuietText: string;

implementation

const
  Hidden: WideString = 'latehidden';

function LateQuietText: string;
begin
  Result := string(Hidden);
end;

end.
