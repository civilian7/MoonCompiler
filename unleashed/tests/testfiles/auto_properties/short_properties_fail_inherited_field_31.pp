{ %FAIL }
{ %OPT=-Sew -vw }
program short_properties_fail_inherited_field_31;

{$mode unleashed}

// an inherited property and a field of its name: without a type it is the
// inherited one (with a warning), with a type a new one on the field
type
  TBase = class
  private
    FInner: Integer;
  public
    property Text: Integer read FInner write FInner;
  end;

  TShown = class(TBase)
  private
    FText: Integer := 5;
  public
    property Text;
    function Field: Integer;
  end;

  TNew = class(TBase)
  private
    FText: String := 'new';
  public
    property Text: String;
  end;

function TShown.Field: Integer;
begin
  Result := FText;
end;

var
  S: TShown;
  N: TNew;
begin
  S := TShown.Create;
  S.Text := 3;
  if (TBase(S).Text <> 3) or (S.Field <> 5) then
    Halt(1);
  S.Free;
  N := TNew.Create;
  if (N.Text <> 'new') or (TBase(N).Text <> 0) then
    Halt(2);
  N.Free;
end.
