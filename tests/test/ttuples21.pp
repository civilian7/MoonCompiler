{$mode unleashed}
program ttuples21;

{ (target, target, ...) := tuple, where a target is more than a variable: an array element, a field, a property.
  Elements used to be left as they were without a word. }

type
  TPoint3 = record
    X, Y: Integer;
  end;

  TBox = class
  private
    FLeft, FRight: Integer;
    FCells: array[0..3] of Byte;
    FSets: Integer;
    function GetItem(I: Integer): Integer;
    procedure SetItem(I, AValue: Integer);
    procedure SetRight(AValue: Integer);
  public
    procedure Turn;
    property Left: Integer read FLeft write FLeft;
    property Right: Integer read FRight write SetRight;
    property Items[I: Integer]: Integer read GetItem write SetItem;
  end;

var
  Calls: Integer = 0;

procedure Check(ACondition: Boolean; ACode: Integer);
begin
  if not ACondition then
    Halt(ACode);
end;

function TBox.GetItem(I: Integer): Integer;
begin
  Result := FCells[I];
end;

procedure TBox.SetItem(I, AValue: Integer);
begin
  FCells[I] := AValue;
end;

procedure TBox.SetRight(AValue: Integer);
begin
  FRight := AValue;
  Inc(FSets);
end;

procedure TBox.Turn;
begin
  (FLeft, FRight) := (FRight, FLeft);
  (FCells[0], FCells[3]) := (FCells[3], FCells[0]);
end;

function Next: Integer;
begin
  Inc(Calls);
  Result := Calls;
end;

procedure Shuffle(var A: array of Integer; I, J: Integer);
begin
  (A[I], A[J]) := (A[J], A[I]);
end;

var
  Bytes: array[0..3] of Byte = (1, 2, 3, 4);
  Numbers: array[0..3] of Integer = (1, 2, 3, 4);
  Texts: array of string;
  Grid: array[0..1, 0..1] of Integer = ((1, 2), (3, 4));
  P: TPoint3;
  R: ^TPoint3;
  Box: TBox;
  I, J, K: Integer;
  S, T: string;
begin
  I := 0;
  J := 2;
  (Bytes[I], Bytes[J]) := (Bytes[J], Bytes[I]);
  Check((Bytes[0] = 3) and (Bytes[1] = 2) and (Bytes[2] = 1) and (Bytes[3] = 4), 1);
  (Numbers[I + 1], Numbers[J + 1]) := (Numbers[J + 1], Numbers[I + 1]);
  Check((Numbers[1] = 4) and (Numbers[3] = 2), 2);
  (Numbers[0], Numbers[1], Numbers[2]) := (Numbers[1], Numbers[2], Numbers[0]);
  Check((Numbers[0] = 4) and (Numbers[1] = 3) and (Numbers[2] = 1), 3);
  Shuffle(Numbers, 0, 3);
  Check((Numbers[0] = 2) and (Numbers[3] = 4), 4);

  SetLength(Texts, 2);
  Texts[0] := 'a' + Chr(Ord('0') + I);
  Texts[1] := 'b' + Chr(Ord('0') + J);
  (Texts[0], Texts[1]) := (Texts[1], Texts[0]);
  Check((Texts[0] = 'b2') and (Texts[1] = 'a0'), 5);
  (Grid[0][1], Grid[1, 0]) := (Grid[1, 0], Grid[0][1]);
  Check((Grid[0, 1] = 3) and (Grid[1, 0] = 2), 6);

  (P.X, P.Y) := (5, 6);
  R := @P;
  (R^.X, R^.Y) := (R^.Y, R^.X);
  Check((P.X = 6) and (P.Y = 5), 7);
  (_, P.X) := (1, 7);
  Check((P.X = 7) and (P.Y = 5), 8);

  Box := TBox.Create;
  (Box.Left, Box.Right) := (1, 2);
  Check((Box.Left = 1) and (Box.Right = 2) and (Box.FSets = 1), 9);
  (Box.Items[0], Box.Items[3]) := (10, 13);
  Box.Turn;
  Check((Box.Left = 2) and (Box.Right = 1) and (Box.Items[0] = 13) and (Box.Items[3] = 10), 10);
  (Box.Items[0], Box.Items[3]) := (Box.Items[3], Box.Items[0]);
  Check((Box.Items[0] = 10) and (Box.Items[3] = 13), 11);
  with Box do
    (Left, Right) := (Right, Left);
  Check((Box.Left = 1) and (Box.Right = 2), 12);
  Box.Free;

  { every target is found once, and before the first one is written }
  (Numbers[Next], Numbers[Next]) := (70, 80);
  Check((Calls = 2) and (Numbers[1] = 70) and (Numbers[2] = 80), 13);
  K := 0;
  (K, Numbers[K]) := (3, 90);
  Check((K = 3) and (Numbers[0] = 90) and (Numbers[3] = 4), 14);

  { a text with two owners is not changed for the other one }
  S := 'x' + Chr(Ord('0') + I) + 'z';
  T := S;
  (S[1], S[3]) := (S[3], S[1]);
  Check((S = 'z0x') and (T = 'x0z'), 15);
  K := 1;
  T := Texts[0];
  (K, Texts[0][K], Texts[0][K + 1]) := (2, Texts[0][2], Texts[0][1]);
  Check((K = 2) and (Texts[0] = '2b') and (T = 'b2'), 18);

  (I, J) := (J, I);
  Check((I = 2) and (J = 0), 16);
  (I) := 9;
  Check(I = 9, 17);
end.
