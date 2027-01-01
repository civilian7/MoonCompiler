program short_properties_inherited_28;

{$mode unleashed}

// an inherited property written without a type is still the inherited one
type
  TBase = class
  private
    FText: Integer;
  protected
    property Text: Integer read FText write FText;
  end;

  TShown = class(TBase)
  public
    property Text;
  end;

var
  S: TShown;
begin
  S := TShown.Create;
  S.Text := 3;
  if TBase(S).Text <> 3 then
    Halt(1);
  S.Free;
end.
