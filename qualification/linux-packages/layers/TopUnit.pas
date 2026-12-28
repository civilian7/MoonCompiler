unit TopUnit;

interface

uses
  SysUtils, BaseUnit, MidUnit;

type
  TPuppy = class(TDog)
  public
    function Sound: string; override;
  end;

function PuppyClass: TAnimalClass;
procedure FailDeep;
function CatchMid: string;

implementation

uses
  Trace;

function TPuppy.Sound: string;
begin
  Result := 'yip ' + inherited Sound;
end;

function PuppyClass: TAnimalClass;
begin
  Result := TPuppy;
end;

procedure FailDeep;
var
  Puppy: TPuppy;
begin
  Puppy := TPuppy.Create;
  try
    Puppy.Fail('toppkg');
  finally
    Puppy.Free;
  end;
end;

function CatchMid: string;
begin
  try
    RaiseMid;
    Result := 'not raised';
  except
    on E: EMid do
      Result := 'EMid ' + E.Message;
  end;
end;

initialization
  Note('top');
finalization
  WriteLn('final top');
end.
