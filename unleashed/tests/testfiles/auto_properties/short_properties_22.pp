program short_properties_22;

{$mode unleashed}

// a field with an initial value and the property of its name, written without a
// type: every constructor gives the value, once, before its own body
type
  TColor = (Red, Green, Blue);
  TColors = set of TColor;

  TBase = class
  public
    constructor Create; virtual;
    constructor Named(const AName: String);
  end;

  TPerson = class(TBase)
  private
    FAge: Integer := 7;
    FName: String := 'none';
    FRate: Double := 1;
    FColor: TColor := Blue;
    FColors: TColors := [Red, Blue];
    FNext: TObject := nil;
    FA, FB: Integer = -3;
    FPlain: Integer;
    FSet: Integer := 5;
    class var FCount: Integer;
    procedure SetAge(AValue: Integer);
    function GetPlain: Integer;
  public
    constructor Create; override;
    constructor Aged(AAge: Integer);
    property Age;
    property Name;
    property Rate; readonly;
    property Color default Blue;
    property Colors;
    property Next;
    property A;
    property B: Integer;
    property Plain read GetPlain;
    property Checked: Integer = 9;
    class property Count;
  end;

  TSetter = class
  private
    FAge: Integer := 2;
    procedure SetAge(AValue: Integer);
  public
    property Age write SetAge;
  end;

  // no constructor; a value of its own besides the inherited ones
  TKid = class(TPerson)
  private
    FSchool: String := 'elementary';
  public
    property School;
  end;

  TOwn = class
  private
    FValue: Integer := 11;
  public
    class function NewInstance: TObject; override;
    property Value;
  end;

  TList<T> = class
  private
    FItem: T;
    FSize: Integer := 4;
  public
    property Item;
    property Size;
  end;

  TPoint3 = record
  private
    FX: Integer;
  public
    property X;
  end;

  TOld = object
    FValue: Integer := 6;
    constructor Init;
    property Value;
  end;

  TPersonClass = class of TBase;

var
  Made: Integer;

constructor TBase.Create;
begin
end;

constructor TBase.Named(const AName: String);
begin
end;

procedure TPerson.SetAge(AValue: Integer);
begin
  FAge := AValue;
end;

function TPerson.GetPlain: Integer;
begin
  Result := FPlain + 1;
end;

constructor TPerson.Create;
begin
  inherited;
  if FSet <> 5 then
    Halt(40);
end;

constructor TPerson.Aged(AAge: Integer);
begin
  FAge := AAge;
  Create;
end;

procedure TSetter.SetAge(AValue: Integer);
begin
  FAge := AValue * 2;
end;

class function TOwn.NewInstance: TObject;
begin
  Inc(Made);
  Exit(inherited NewInstance);
end;

constructor TOld.Init;
begin
end;

procedure Check(AOk: Boolean; ACode: Integer);
begin
  if not AOk then
  begin
    WriteLn('failed ', ACode);
    Halt(ACode);
  end;
end;

var
  P: TPerson;
  K: TKid;
  S: TSetter;
  W: TOwn;
  L: TList<String>;
  R: TPoint3;
  O: TOld;
  C: TPersonClass;
begin
  P := TPerson.Create;
  Check(P.Age = 7, 1);
  Check(P.Name = 'none', 2);
  Check(P.Rate = 1, 3);
  Check(P.Color = Blue, 4);
  Check(P.Colors = [Red, Blue], 5);
  Check(P.Next = nil, 6);
  Check((P.A = -3) and (P.B = -3), 7);
  Check((P.Plain = 1) and (P.Checked = 9), 8);
  P.Age := 20;
  P.Name := 'Kim';
  P.B := 1;
  Check((P.Age = 20) and (P.Name = 'Kim') and (P.B = 1), 9);
  P.Free;

  // a constructor of the parent
  P := TPerson.Named('x');
  Check(P.Age = 7, 10);
  P.Free;
  // one that calls another: what it has set stays
  P := TPerson.Aged(3);
  Check(P.Age = 3, 11);
  P.Free;
  // through a class reference
  C := TKid;
  K := TKid(C.Create);
  Check((K.Age = 7) and (K.School = 'elementary'), 12);
  K.Free;

  TPerson.Count := 5;
  Check(TKid.Count = 5, 13);

  S := TSetter.Create;
  Check(S.Age = 2, 14);
  S.Age := 5;
  Check(S.Age = 10, 15);
  S.Free;

  W := TOwn.Create;
  Check((W.Value = 11) and (Made = 1), 16);
  W.Free;

  L := TList<String>.Create;
  L.Item := 'x';
  Check((L.Item = 'x') and (L.Size = 4), 17);
  L.Free;

  R.X := 4;
  Check(R.X = 4, 18);

  O.Init;
  Check(O.Value = 6, 19);
  WriteLn('ok');
end.
