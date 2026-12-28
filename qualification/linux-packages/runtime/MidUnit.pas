unit MidUnit;

{$mode delphi}

interface

uses
  Api, LowUnit;

type
  TMid = class(TLow)
  public
    function Speak: string; override;
  end;

implementation

resourcestring
  SMid = 'mid';

threadvar
  Depth: array[0..3000] of Int64;

function TMid.Speak: string;
begin
  { a large threadvar: more pages of every block }
  Inc(Depth[3000]);
  Result := SMid + ' ' + inherited Speak;
end;

initialization
  Note('mid');
  Add(TMid);
finalization
  Note('~mid');
end.
