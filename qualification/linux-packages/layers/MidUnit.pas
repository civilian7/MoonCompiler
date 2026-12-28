unit MidUnit;

interface

uses
  SysUtils, Classes, BaseUnit;

type
  EMid = class(EBase);

  TDog = class(TAnimal, IGreet)
  private
    FRefs: Integer;
  protected
    function QueryInterface(constref IID: TGUID; out Obj): HResult; {$IFDEF WINDOWS}stdcall{$ELSE}cdecl{$ENDIF};
    function _AddRef: Integer; {$IFDEF WINDOWS}stdcall{$ELSE}cdecl{$ENDIF};
    function _Release: Integer; {$IFDEF WINDOWS}stdcall{$ELSE}cdecl{$ENDIF};
  public
    function Sound: string; override;
    function Greet(const AName: string): string;
  end;

  TNames = class(TStringList)
  public
    function Joined: string;
  end;

procedure RaiseMid;
function NewDog: IGreet;
function Words: TBox<string>;

implementation

uses
  Trace;

function TDog.QueryInterface(constref IID: TGUID; out Obj): HResult;
begin
  if GetInterface(IID, Obj) then
    Result := S_OK
  else
    Result := E_NOINTERFACE;
end;

function TDog._AddRef: Integer;
begin
  Inc(FRefs);
  Result := FRefs;
end;

function TDog._Release: Integer;
begin
  Dec(FRefs);
  Result := FRefs;
  if FRefs = 0 then
    Destroy;
end;

function TDog.Sound: string;
begin
  Result := 'woof';
end;

function TDog.Greet(const AName: string): string;
begin
  Result := Greeting + ' ' + AName;
end;

function TNames.Joined: string;
begin
  Delimiter := '+';
  Result := DelimitedText;
end;

procedure RaiseMid;
begin
  raise EMid.Create('raised in midpkg');
end;

function NewDog: IGreet;
begin
  Result := TDog.Create;
end;

function Words: TBox<string>;
begin
  Result := TBox<string>.Create;
  Result.Add('one');
  Result.Add('two');
end;

initialization
  Note('mid');
finalization
  WriteLn('final mid');
end.
