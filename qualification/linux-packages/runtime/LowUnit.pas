unit LowUnit;

{$mode delphi}

interface

uses
  Api;

type
  TLow = class(TPlugin)
  public
    function Speak: string; override;
  end;

{ counts its calls in the calling thread }
function LowCount: Integer;

implementation

threadvar
  Count: Integer;
  Words: string;

function LowCount: Integer;
begin
  Inc(Count);
  Words := Words + 'x';
  if Length(Words) <> Count then
    Result := -1
  else
    Result := Count;
end;

function TLow.Speak: string;
begin
  Result := 'low ' + inherited Speak;
end;

initialization
  Note('low');
  Add(TLow);
finalization
  Note('~low');
end.
