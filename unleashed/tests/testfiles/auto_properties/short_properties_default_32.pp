program short_properties_default_32;

{$mode unleashed}

// the initial value of a field is the default of its property, and the default
// of a short property its initial value: a stream gives back what it was given
uses
  Classes, SysUtils, TypInfo;

type
  TColor = (Red, Green, Blue);
  TColors = set of TColor;

  TPart = class(TComponent)
  private
    FAge: Integer := 7;
    FName2: String := 'none';
    FEmpty: String := '';
    FRate: Double := 1.5;
    FTenth: Double := 0.1;
    FColor: TColor := Blue;
    FColors: TColors := [Red, Blue];
    FBig: Int64 := Int64(1) shl 40;
    FWide: Int64 := 4294967295;
    FOpen: Boolean := True;
    FPlain: Integer;
    FGiven: Integer;
    FHand: Integer := 3;
    FClassic: Integer := 4;
    FAlways: Integer := 5;
    FSet: Integer;
    procedure SetSet(AValue: Integer);
  published
    property Age;
    property Name2;
    property Empty;
    property Rate;
    property Tenth;
    property Color;
    property Colors;
    property Big;
    property Wide;
    property Open;
    property Plain;
    property Given default 12;
    property Hand default 3;
    property Classic: Integer read FClassic write FClassic;
    property Always nodefault;
    property SetIt: Integer default 8;
    property &Set write SetSet default 9;
    property Auto: Integer = 6;
  end;

procedure TPart.SetSet(AValue: Integer);
begin
  FSet := AValue;
end;

procedure Check(AOk: Boolean; ACode: Integer);
begin
  if not AOk then
  begin
    WriteLn('failed ', ACode);
    Halt(ACode);
  end;
end;

function DefaultOf(const AName: String): Integer;
begin
  Result := GetPropInfo(TPart, AName)^.Default;
end;

function Copied(APart: TPart; out ASize: Int64): TPart;
begin
  var Stream := TMemoryStream.Create;
  Stream.WriteComponent(APart);
  ASize := Stream.Size;
  Stream.Position := 0;
  Result := TPart.Create(nil);
  Stream.ReadComponent(Result);
  Stream.Free;
end;

const
  None = Low(Integer);

var
  A, B: TPart;
  Size, More: Int64;
begin
  Check(DefaultOf('Age') = 7, 1);
  Check(DefaultOf('Name2') = None, 2);
  Check(DefaultOf('Empty') = 0, 3);
  Check(DefaultOf('Tenth') = None, 4);
  Check(DefaultOf('Color') = Ord(Blue), 5);
  Check(DefaultOf('Colors') = 5, 6);
  Check((DefaultOf('Big') = None) and (DefaultOf('Wide') = None), 7);
  Check(DefaultOf('Open') = 1, 8);
  Check(DefaultOf('Plain') = None, 9);
  Check((DefaultOf('Given') = 12) and (DefaultOf('Hand') = 3) and (DefaultOf('Classic') = 4), 10);
  Check((DefaultOf('Always') = None) and (DefaultOf('SetIt') = 8) and (DefaultOf('Auto') = 6), 11);

  A := TPart.Create(nil);
  Check((A.Given = 12) and (A.Hand = 3) and (A.SetIt = 8) and (A.&Set = 9) and (A.Plain = 0), 12);

  // everything to zero or empty, and back
  A.Age := 0; A.Name2 := ''; A.Rate := 0; A.Tenth := 0; A.Color := Red; A.Colors := []; A.Big := 0; A.Wide := -1;
  A.Open := False; A.Given := 0; A.Hand := 0; A.Classic := 0; A.SetIt := 0; A.&Set := 0; A.Auto := 0;
  B := Copied(A, More);
  Check((B.Age = 0) and (B.Name2 = '') and (B.Rate = 0) and (B.Tenth = 0) and (B.Color = Red) and (B.Colors = []), 13);
  Check((B.Big = 0) and (B.Wide = -1) and not B.Open and (B.Given = 0) and (B.Hand = 0) and (B.Classic = 0), 14);
  Check((B.SetIt = 0) and (B.&Set = 0) and (B.Auto = 0), 15);
  A.Free;
  B.Free;

  // the initial values are left out
  A := TPart.Create(nil);
  B := Copied(A, Size);
  Check((Size < More) and (B.Age = 7) and (B.Name2 = 'none') and (B.Rate = 1.5) and (B.Tenth = 0.1) and (B.&Set = 9), 16);
  A.Free;
  B.Free;
  WriteLn('ok');
end.
