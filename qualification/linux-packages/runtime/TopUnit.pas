unit TopUnit;

{$mode delphi}

interface

uses
  Api, LowUnit, MidUnit;

type
  ETop = class(EPlugin);

  TTop = class(TMid)
  public
    function Speak: string; override;
    procedure Fail(const AText: string); override;
  end;

implementation

function TTop.Speak: string;
begin
  Result := 'top ' + inherited Speak;
end;

procedure TTop.Fail(const AText: string);
var
  Held: string;
begin
  Held := AText + ' ' + Speak;
  try
    raise ETop.Create(Held);
  finally
    Note('finally');
  end;
end;

initialization
  Note('top');
  Add(TTop);
finalization
  Note('~top');
end.
