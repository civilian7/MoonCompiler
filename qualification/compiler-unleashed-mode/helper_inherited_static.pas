program helper_inherited_static;

{ "inherited Show" in a class helper calls the helped class's own method
  statically (Delphi), not virtually: a descendant overriding Show and calling
  the helper from its override does not loop. }
{$mode unleashed}

type
  TBase = class
    procedure Show; virtual;
  end;

  TBaseHelper = class helper for TBase
    procedure Show;
  end;

  TLeaf = class(TBase)
    procedure Show; override;
  end;

var
  Calls: Integer;

procedure TBase.Show;
begin
  Inc(Calls);
  Write('base ');
end;

procedure TBaseHelper.Show;
begin
  Write('helper ');
  inherited Show;
end;

procedure TLeaf.Show;
begin
  Write('leaf ');
  inherited Show;
end;

begin
  var Leaf := TLeaf.Create;
  Leaf.Show;
  WriteLn(Calls);
  Leaf.Free;
end.
