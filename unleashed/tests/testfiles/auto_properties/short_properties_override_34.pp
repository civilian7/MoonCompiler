{ %OPT=-Sew -vw }
program short_properties_override_34;

{$mode unleashed}

// "override" says that the inherited property is meant: no warning about FText
type
  TBase = class
  private
    FInner: Integer;
    function GetItem(AIndex: Integer): Integer;
  protected
    property Text: Integer read FInner write FInner;
    property Size: Integer read FInner write FInner;
    property Items[AIndex: Integer]: Integer read GetItem;
  end;

  TShown = class(TBase)
  private
    FText: String;
    function GetDouble: Integer;
  public
    property Text; override;
    property Size read GetDouble default 4; override;
    property Items; override; default;
    property Note: String read FText;
  end;

function TBase.GetItem(AIndex: Integer): Integer;
begin
  Result := FInner + AIndex;
end;

function TShown.GetDouble: Integer;
begin
  Result := Text * 2;
end;

var
  S: TShown;
begin
  S := TShown.Create;
  S.Text := 3;
  if (TBase(S).Text <> 3) or (S.Size <> 6) or (S[1] <> 4) or (S.Note <> '') then
    Halt(1);
  S.Size := 5;
  if S.Text <> 5 then
    Halt(2);
  S.Free;
end.
