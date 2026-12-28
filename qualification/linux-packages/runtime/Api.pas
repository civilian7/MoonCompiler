unit Api;

{ in a package the host links and the loaded packages require: what they share }

{$mode delphi}

interface

uses
  SysUtils, Classes;

type
  EPlugin = class(Exception);

  ISpeaker = interface
    ['{5D5E1E2B-6E0B-4F3A-9E52-6C3A0C8F2B11}']
    function Speak: string;
  end;

  TPlugin = class(TInterfacedPersistent, ISpeaker)
  public
    constructor Create; virtual;
    function Speak: string; virtual;
    procedure Fail(const AText: string); virtual;
  end;
  TPluginClass = class of TPlugin;

var
  { set while several threads run the code that notes: Note does nothing }
  Quiet: Boolean;
  Trace: string;
  Plugins: array of TPluginClass;

procedure Note(const AText: string);
procedure Add(AClass: TPluginClass);

implementation

constructor TPlugin.Create;
begin
  inherited Create;
end;

function TPlugin.Speak: string;
begin
  Result := 'plugin';
end;

procedure TPlugin.Fail(const AText: string);
begin
  raise EPlugin.Create(AText);
end;

procedure Note(const AText: string);
begin
  if not Quiet then
    Trace := Trace + AText + ';';
end;

procedure Add(AClass: TPluginClass);
begin
  SetLength(Plugins, Length(Plugins) + 1);
  Plugins[High(Plugins)] := AClass;
end;

end.
