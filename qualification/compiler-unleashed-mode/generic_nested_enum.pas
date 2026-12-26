program generic_nested_enum;
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

uses
  TypInfo, generic_nested_enum_base, generic_nested_enum_first, generic_nested_enum_second;

type
  TBox<T> = class
  type
    TColor = (Red, Green, Blue);
    TGap = (Small = 3, Big = 7);
    TColors = set of TColor;
    TNarrow = 1..5;
    TRow = array[TColor] of T;
    TSolo = (Only);
    TPoint = (X, Y: Integer; Z: T);
    TPlace = (T, Integer);
    TPart = record
      Color: TColor;
    end;
  var
    Color: TColor;
    Colors: TColors;
    Narrow: TNarrow;
    Row: TRow;
    Solo: TSolo;
    Point: TPoint;
    Place: TPlace;
    Part: TPart;
    Side: (Left, Right);
    function Describe(C: TColor): string;
    function Has(C: TColor): Boolean;
  end;
  TKid<T> = class(TBox<T>)
    procedure Paint;
  end;
{$SCOPEDENUMS ON}
  TScoped<T> = class
  type
    TLevel = (Low, High);
  var
    Level: TLevel;
    procedure Raise_;
  end;
{$SCOPEDENUMS OFF}

{ names of the enums do not leave the generic }
var
  Red: Integer;
  Blue: string;

function TBox<T>.Describe(C: TColor): string;
begin
  Side := Right;
  Part.Color := C;
  case Part.Color of
    Red: Result := 'red';
    Green: Result := 'green';
    Blue: Result := 'blue';
  end;
end;

function TBox<T>.Has(C: TColor): Boolean;
begin
  Result := C in Colors;
end;

procedure TKid<T>.Paint;
begin
  Color := TBox<T>.TColor.Blue;
end;

procedure TScoped<T>.Raise_;
begin
  Level := TLevel.High;
end;

var
  I: TBox<Integer>;
  S: TBox<string>;
  K: TKid<Byte>;
  L: TScoped<Integer>;
  A, B: TOwner<Word>;
  E: TOwner<Word>.TState;
begin
  Red := 7;
  Blue := 'sky';
  I := TBox<Integer>.Create;
  S := TBox<string>.Create;
  I.Color := TBox<Integer>.TColor.Blue;
  I.Colors := [TBox<Integer>.TColor.Red, TBox<Integer>.TColor.Blue];
  I.Narrow := 4;
  I.Row[TBox<Integer>.TColor.Green] := 9;
  S.Row[TBox<string>.TColor.Red] := 'q';
  Writeln(I.Describe(I.Color), ' ', S.Describe(TBox<string>.Green), ' ', I.Has(TBox<Integer>.TColor.Blue), ' ',
    I.Has(TBox<Integer>.TColor.Green), ' ', I.Narrow, ' ', I.Row[TBox<Integer>.TColor.Green], ' ',
    S.Row[TBox<string>.TColor.Red], ' ', Ord(I.Side), ' ', Red, ' ', Blue);
  I.Point := (1, 2, 3);
  S.Place := ('w', 8);
  Writeln(I.Point.X, I.Point.Y, I.Point.Z, S.Place._1, S.Place._2, ' ', Ord(I.Solo), ' ',
    Ord(TBox<Char>.TGap.Big), ' ', TypeInfo(TBox<Integer>.TColor) = TypeInfo(TBox<string>.TColor));
  K := TKid<Byte>.Create;
  K.Paint;
  L := TScoped<Integer>.Create;
  L.Raise_;
  Writeln(Ord(K.Color), ' ', Ord(L.Level), ' ', L.Level = TScoped<Integer>.TLevel.High);
  { the same specialization made in two units }
  A := MakeFirst;
  B := MakeSecond;
  E := A.State;
  A.Next(E);
  Write(Ord(E), ' ', E = B.State, ' ', E in A.States, ' ');
  CopyFirst(B.State, A.State);
  B.States := A.States;
  Writeln(Ord(A.State), ' ', A.State in B.States, ' ', Ord(A.Inner.Deep));
end.
