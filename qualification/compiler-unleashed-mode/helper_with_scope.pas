program helper_with_scope;

{ With several helpers active a name in a with statement, in a helper's own
  method and in a class method is the member that the same name after a point
  is: every line has the value after the point first. }
{$mode unleashed}
{$warn 5103 off}
{$warn 5104 off}

type
  TBase = class
  protected
    FLeft: Single;
  public
    const Tag = 'base';
    property Left: Single read FLeft write FLeft;
    property Top: Single read FLeft;
    procedure InBase;
  end;
  TThing = class(TBase)
  public
    const Mark = 'thing';
    procedure InThing;
  end;
  TPlace = record
    X: Integer;
    const Tag = 'place';
  end;
  THost = class
    X: Integer;
    const Kind = 'host';
    procedure Run(const Place: TPlace; Thing: TThing);
  end;

  { the ancestor's helpers }
  TBaseFirst = class helper for TBase
    const Tag = 'base-first';
    function GetTop: Integer;
    property Top: Integer read GetTop;
  end;
  TBaseSecond = class helper for TBase
    const Extra = 'base-second';
    procedure InBaseSecond;
  end;

  { the type's helpers, the first one with a parent helper }
  TFirstParent = class helper(TBaseFirst) for TThing
    const Mark = 'first-parent';
    const Kind = 'first-parent';
  end;
  TFirst = class helper(TFirstParent) for TThing
    function GetLeft: Integer;
    property Left: Integer read GetLeft;
    class function Make: string; static;
    procedure InFirst;
  end;
  TSecond = class helper for TThing
    function Second: Integer;
    procedure InSecond;
  end;

  TPlaceFirst = record helper for TPlace
    const Tag = 'place-first';
    function GetX: Integer;
    property Twice: Integer read GetX;
  end;
  TPlaceSecond = record helper for TPlace
    function Other: Integer;
    procedure InPlaceSecond;
  end;

  TIntegerFirst = type helper for Integer
    const Kind = 'integer-first';
    function Half: Integer;
  end;
  TIntegerSecond = type helper for Integer
    function InSecond: string;
  end;

  TCall = reference to procedure;

function Whole(A: Integer): string; overload;
begin
  Str(A, Result);
  Result := 'integer ' + Result;
end;

function Whole(A: Single): string; overload;
begin
  Result := 'single';
end;

procedure Show(const What, Point, Bare: string);
begin
  WriteLn(What, ': ', Point, if Point = Bare then ' ok' else ' <> ' + Bare);
end;

procedure TBase.InBase;
begin
  Show('class method', Self.Tag + ' ' + Whole(Self.Top) + ' ' + Self.Extra, Tag + ' ' + Whole(Top) + ' ' + Extra);
end;

procedure TThing.InThing;
begin
  Show('descendant method', Self.Tag + ' ' + Whole(Self.Left) + ' ' + Self.Mark, Tag + ' ' + Whole(Left) + ' ' + Mark);
end;

function TBaseFirst.GetTop: Integer;
begin
  Result := 5;
end;

procedure TBaseSecond.InBaseSecond;
begin
  Show('ancestor helper method', Self.Tag + ' ' + Whole(Self.Top), Tag + ' ' + Whole(Top));
end;

function TFirst.GetLeft: Integer;
begin
  Result := Round(inherited Left) + 1;
end;

class function TFirst.Make: string;
begin
  Result := 'made';
end;

procedure TFirst.InFirst;
begin
  Show('helper with a parent', Self.Mark + ' ' + Whole(Self.Left) + ' ' + Self.Tag, Mark + ' ' + Whole(Left) + ' ' + Tag);
end;

function TSecond.Second: Integer;
begin
  Result := 2;
end;

procedure TSecond.InSecond;
begin
  Show('helper method', Self.Mark + ' ' + Whole(Self.Left) + ' ' + Whole(Self.Top), Mark + ' ' + Whole(Left) + ' ' + Whole(Top));
  with Self do
    Show('helper with self', Self.Mark + ' ' + Whole(Self.Left), Mark + ' ' + Whole(Left));
end;

function TPlaceFirst.GetX: Integer;
begin
  Result := X * 2;
end;

function TPlaceSecond.Other: Integer;
begin
  Result := 0;
end;

procedure TPlaceSecond.InPlaceSecond;
begin
  Show('record helper method', Self.Tag + ' ' + Whole(Self.Twice), Tag + ' ' + Whole(Twice));
end;

function TIntegerFirst.Half: Integer;
begin
  Result := Self div 2;
end;

function TIntegerSecond.InSecond: string;
begin
  Result := if Whole(Self.Half) = Whole(Half) then Self.Kind + ' ' + Kind else 'differs';
end;

{ the target of the with is the instance, not Self }
procedure THost.Run(const Place: TPlace; Thing: TThing);
begin
  X := 1000;
  with Place do
  begin
    Show('record', Place.Tag + ' ' + Whole(Place.Twice) + ' ' + Whole(Place.GetX), Tag + ' ' + Whole(Twice) + ' ' + Whole(GetX));
    var Call: TCall := procedure
      begin
        Show('record, anonymous', Place.Tag + ' ' + Whole(Place.Twice), Tag + ' ' + Whole(Twice));
      end;
    Call();
  end;
  with Thing do
  begin
    Show('class', Thing.Kind + ' ' + Thing.Mark + ' ' + Thing.Tag + ' ' + Thing.Extra, Kind + ' ' + Mark + ' ' + Tag + ' ' + Extra);
    Show('property', Whole(Thing.Left) + ' ' + Whole(Thing.Top) + ' ' + Whole(Thing.Second), Whole(Left) + ' ' + Whole(Top) + ' ' + Whole(Second));
    var Call: TCall := procedure
      begin
        Show('anonymous', Thing.Mark + ' ' + Whole(Thing.Left), Mark + ' ' + Whole(Left));
      end;
    Call();
  end;
  with Thing, Place do
    Show('two targets', Place.Tag + ' ' + Thing.Mark + ' ' + Whole(Thing.Left) + ' ' + Whole(Place.Twice),
      Tag + ' ' + Mark + ' ' + Whole(Left) + ' ' + Whole(Twice));
  with Place do
    with Thing do
      Show('nested', Thing.Tag + ' ' + Whole(Thing.Left) + ' ' + Whole(Place.Twice), Tag + ' ' + Whole(Left) + ' ' + Whole(Twice));
  with TBase(Thing) do
    Show('ancestor', TBase(Thing).Tag + ' ' + Whole(TBase(Thing).Left) + ' ' + Whole(TBase(Thing).Top), Tag + ' ' + Whole(Left) + ' ' + Whole(Top));
  with TThing do
    Show('class reference', TThing.Mark + ' ' + TThing.Make, Mark + ' ' + Make);
end;

begin
  var Place: TPlace;
  Place.X := 7;
  var Thing := TThing.Create;
  Thing.FLeft := 2;
  var Host := THost.Create;
  Host.Run(Place, Thing);
  Thing.InBase;
  Thing.InThing;
  Thing.InBaseSecond;
  Thing.InFirst;
  Thing.InSecond;
  Place.InPlaceSecond;
  WriteLn(Integer(8).InSecond);
end.
