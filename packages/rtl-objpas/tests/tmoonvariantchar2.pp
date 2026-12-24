{ %OPT=-O2 }
program tmoonvariantchar2;

{$mode unleashed}

uses
  SysUtils,
  Variants;

type
  TProbe = class(TInvokeableVariantType)
  public
    SeenType: TVarType;
    SeenText: WideString;
    procedure Clear(var V: TVarData); override;
    procedure Copy(var Dest: TVarData; const Source: TVarData;
      const Indirect: Boolean); override;
    function DoFunction(var Dest: TVarData; const V: TVarData;
      const Name: AnsiString; const Arguments: TVarDataArray): Boolean; override;
    function SetProperty(var V: TVarData; const Name: AnsiString; const Value: TVarData): Boolean; override;
  end;

procedure TProbe.Clear(var V: TVarData);
begin
  V.VType := varEmpty;
end;

procedure TProbe.Copy(var Dest: TVarData; const Source: TVarData;
  const Indirect: Boolean);
begin
  if Indirect and VarDataIsByRef(Source) then
    VarDataCopyNoInd(Dest, Source)
  else
    Dest.VType := Source.VType;
end;

function TProbe.DoFunction(var Dest: TVarData; const V: TVarData;
  const Name: AnsiString; const Arguments: TVarDataArray): Boolean;
begin
  Result := SameText(Name, 'Take') and (Length(Arguments) = 1);
  if Result then
    begin
      SeenType := Arguments[0].VType;
      SeenText := VarToWideStr(Variant(Arguments[0]));
      Variant(Dest) := True;
    end;
end;

function TProbe.SetProperty(var V: TVarData; const Name: AnsiString; const Value: TVarData): Boolean;
begin
  Result := SameText(Name, 'Text');
  if Result then
    begin
      SeenType := Value.VType;
      SeenText := VarToWideStr(Variant(Value));
    end;
end;

procedure Check(AProbe: TProbe; const AText: WideString; ACode: Integer);
begin
  if (AProbe.SeenType <> varOleStr) and (AProbe.SeenType <> varUString) then
    Halt(ACode);
  if AProbe.SeenText <> AText then
    Halt(ACode + 1);
end;

{ one letter: a constant is an AnsiChar to the compiler }
var
  Probe: TProbe;
  Value: Variant;
  Letter: WideChar;
  Accepted: Boolean;
begin
  Probe := TProbe.Create;
  try
    TVarData(Value).VType := Probe.VarType;
    Accepted := Value.Take('A');
    Check(Probe, 'A', 1);
    Value.Text := 'C';
    Check(Probe, 'C', 3);
    Letter := WideChar($AC00);
    Accepted := Value.Take(Letter);
    Check(Probe, Letter, 5);
    Accepted := Value.Take('CD');
    Check(Probe, 'CD', 7);
  finally
    VarClear(Value);
    Probe.Free;
  end;
  WriteLn('ok');
end.
