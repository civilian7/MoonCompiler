program short_impl_header;

{ Delphi: the implementation of a method that is not overloaded may leave out
  the parameter list its declaration has (constructor TLines.Create;). The
  full header still works. }
{$mode unleashed}

type
  TLines = class
  private
    FOwner: TObject;
    FCount: Integer;
  public
    constructor Create(AOwner: TObject);
    procedure Add(AValue: Integer);
  end;

constructor TLines.Create;
begin
  inherited Create;
  FOwner := AOwner;
end;

procedure TLines.Add(AValue: Integer);
begin
  Inc(FCount, AValue);
end;

begin
  var Lines := TLines.Create(nil);
  Lines.Add(4);
  WriteLn(Lines.FCount, ' ', Lines.FOwner = nil);
  Lines.Free;
end.
