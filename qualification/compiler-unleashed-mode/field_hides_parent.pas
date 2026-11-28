program field_hides_parent;

{ A descendant may declare a field with the name of a visible (protected)
  field of its ancestor; the new one hides the old one (Delphi). And an
  interface method may be implemented with const where the interface says
  constref (Delphi's QueryInterface(const IID: TGUID; ...)). }
{$mode unleashed}

type
  TBase = class
  protected
    FAlive: Integer;
  end;

  TLeaf = class(TBase)
  private
    FAlive: string;
  public
    procedure Fill;
  end;

  ICheck = interface
    ['{0B1A7C1E-1D2B-4C3D-9E4F-5A6B7C8D9E0F}']
    function Check(constref AId: TGUID): Integer;
  end;

  TChecker = class(TInterfacedObject, ICheck)
    function Check(const AId: TGUID): Integer;
  end;

procedure TLeaf.Fill;
begin
  FAlive := 'leaf';
  TBase(Self).FAlive := 7;
end;

function TChecker.Check(const AId: TGUID): Integer;
begin
  Result := AId.D1 and $FF;
end;

const
  Id: TGUID = '{00000042-0000-0000-0000-000000000000}';

begin
  var Leaf := TLeaf.Create;
  Leaf.Fill;
  var Checker: ICheck := TChecker.Create;
  WriteLn(Leaf.FAlive, ' ', TBase(Leaf).FAlive, ' ', Checker.Check(Id));
  Leaf.Free;
end.
