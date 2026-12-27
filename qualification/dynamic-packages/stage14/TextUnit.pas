unit TextUnit;

{$mode delphi}
{$modeswitch unicodestrings}

{ typed constants whose text is a resourcestring, and WideString ones, in a package the host is linked with }

interface

resourcestring
  SFirst = 'one';
  SSecond = 'two';

const
  Names: array[0..1] of string = (SFirst, SSecond);
  Wide: WideString = 'wide';

type
  TShow = procedure;

var
  { what the initialization saw }
  AtStart: string;
  { set by the package loaded at run time: prints its strings }
  ShowLate: TShow;

implementation

initialization
  AtStart := Names[0] + Names[1] + string(Wide);

end.
