unit LateUnit;

{$mode delphi}
{$modeswitch unicodestrings}

{ in a package the host loads while it runs: the constants are there before the initialization, one that follows a
  resourcestring of a package loaded before has that one's value of now }

interface

implementation

uses
  TextUnit, LateQuiet;

resourcestring
  SLate = 'late';

const
  Own: string = SLate;
  Other: string = SFirst;
  Wide: WideString = 'latewide';

procedure Show;
begin
  WriteLn('late: ', SLate, ' ', Own, ' ', Other, ' ', string(Wide), ' ', LateQuietText);
end;

initialization
  WriteLn('late init: ', Own, ' ', Other, ' ', string(Wide), ' ', LateQuietText);
  ShowLate := Show;

finalization
  ShowLate := nil;
  WriteLn('late end: ', Own, ' ', string(Wide));

end.
