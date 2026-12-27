{ A Variant assigned to an integer type shorter than Integer, or to an
  enumeration: what the type cannot hold raises. An explicit cast keeps the low
  bits. The same for an OleVariant. }
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
uses
  SysUtils, Variants;
type
  TDistinct = type Byte;
  TPercent = 0..100;
  TSigned = -5..5;
  TYear = 1900..2100;
  TKind = (kA, kB, kC, kD);
  TMiddle = kB..kC;
  TSparse = (sLow = -2, sHigh = 300);
  THolder = class
  private
    FCount: Byte;
  public
    property Count: Byte read FCount write FCount;
  end;
  TPair = record
    B: Byte;
    W: Word;
  end;

const
  Error = -99999;

var
  Failures: Integer = 0;
  Value: Variant;
  Ole: OleVariant;

procedure Check(const Name: string; Actual, Expected: Int64);
begin
  if Actual <> Expected then
    begin
      Inc(Failures);
      WriteLn(Name, ' is ', Actual, ', not ', Expected);
    end;
end;

function TakeByte(B: Byte): Integer;
begin
  Result := B;
end;

function TakeConst(const B: Word): Integer;
begin
  Result := B;
end;

function ResultByte: Byte;
begin
  Result := Value;
end;

function Convert(Kind: Integer): Int64;
var
  B: Byte; S: ShortInt; W: Word; I: SmallInt;
  D: TDistinct; P: TPercent; N: TSigned; Y: TYear;
  E: TKind; M: TMiddle; Z: TSparse;
  H: THolder; R: TPair; A: array[0..1] of Byte;
begin
  Result := 0;
  H := nil;
  try
    try
      case Kind of
        0: begin B := Value; Result := B; end;
        1: begin S := Value; Result := S; end;
        2: begin W := Value; Result := W; end;
        3: begin I := Value; Result := I; end;
        4: begin B := Ole; Result := B; end;
        5: begin S := Ole; Result := S; end;
        6: begin W := Ole; Result := W; end;
        7: begin I := Ole; Result := I; end;
        8: Result := TakeByte(Value);
        9: Result := TakeByte(Ole);
        10: Result := TakeConst(Value);
        11: Result := ResultByte;
        12: begin D := Value; Result := D; end;
        13: begin P := Value; Result := P; end;
        14: begin N := Value; Result := N; end;
        15: begin Y := Value; Result := Y; end;
        16: begin H := THolder.Create; H.Count := Value; Result := H.Count; end;
        17: begin R.B := Value; Result := R.B; end;
        18: begin A[1] := Value; Result := A[1]; end;
        20: Result := Byte(Value);
        21: Result := ShortInt(Value);
        22: Result := Word(Value);
        23: Result := SmallInt(Value);
        24: Result := Byte(Ole);
        25: Result := ShortInt(Ole);
        26: Result := Word(Ole);
        27: Result := SmallInt(Ole);
        28: Result := TDistinct(Value);
        29: Result := TakeByte(Byte(Value));
        30: Result := Byte(Value) + 1;
        31: Result := Ord(Byte(Value) = 44);
        40: begin E := Value; Result := Ord(E); end;
        41: begin M := Value; Result := Ord(M); end;
        42: begin Z := Value; Result := Ord(Z); end;
        43: begin E := Ole; Result := Ord(E); end;
        44: Result := Ord(TKind(Value));
      end;
    except
      on EVariantOverflowError do Result := Error;
      on ERangeError do
        if Kind >= 40 then Result := Error else raise;
    end;
  finally
    H.Free;
  end;
end;

{ Byte, ShortInt, Word, SmallInt }
procedure Row(const Name: string; const V: Variant; B, S, W, I: Int64);
var
  Each: Integer;
  Expected: array[0..3] of Int64;
begin
  Value := V;
  Ole := V;
  Expected[0] := B; Expected[1] := S; Expected[2] := W; Expected[3] := I;
  for Each := 0 to 7 do
    Check(Name + ', kind ' + IntToStr(Each), Convert(Each), Expected[Each and 3]);
  for Each := 8 to 9 do
    Check(Name + ', kind ' + IntToStr(Each), Convert(Each), B);
  Check(Name + ', kind 10', Convert(10), W);
  for Each := 11 to 12 do
    Check(Name + ', kind ' + IntToStr(Each), Convert(Each), B);
  for Each := 16 to 18 do
    Check(Name + ', kind ' + IntToStr(Each), Convert(Each), B);
end;

procedure Casts(const Name: string; const V: Variant; B, S, W, I: Int64);
var
  Each: Integer;
  Expected: array[0..3] of Int64;
begin
  Value := V;
  Ole := V;
  Expected[0] := B; Expected[1] := S; Expected[2] := W; Expected[3] := I;
  for Each := 20 to 27 do
    Check(Name + ', kind ' + IntToStr(Each), Convert(Each), Expected[Each and 3]);
  Check(Name + ', kind 28', Convert(28), B);
  Check(Name + ', kind 29', Convert(29), B);
  if B <> Error then
    begin
      Check(Name + ', kind 30', Convert(30), B + 1);
      Check(Name + ', kind 31', Convert(31), Ord(B = 44));
    end;
end;

procedure Kinds(const Name: string; const V: Variant; E, M, Z: Int64);
begin
  Value := V;
  Ole := V;
  Check(Name + ' as TKind', Convert(40), E);
  Check(Name + ' as TMiddle', Convert(41), M);
  Check(Name + ' as TSparse', Convert(42), Z);
  Check(Name + ' as TKind from OleVariant', Convert(43), E);
end;

procedure References;
var
  Number: Integer;
  Inner: Variant;
begin
  Value := Unassigned;
  Number := 300;
  TVarData(Value).VType := varInteger or varByRef;
  TVarData(Value).VPointer := @Number;
  Check('a reference to 300', Convert(0), Error);
  Check('a reference to 300, Word', Convert(2), 300);
  Check('a reference to 300, cast', Convert(20), 44);
  Number := 200;
  Check('a reference to 200', Convert(0), 200);
  TVarData(Value).VType := varEmpty;
  Inner := 300;
  TVarData(Value).VType := varVariant or varByRef;
  TVarData(Value).VPointer := @Inner;
  Check('a reference to a Variant', Convert(0), Error);
  Inner := True;
  Check('a reference to True', Convert(0), 255);
  TVarData(Value).VType := varEmpty;
end;

procedure Loops;
var
  B: Byte;
  Count: Integer;
begin
  Value := 3;
  Count := 0;
  for B := 1 to Value do
    Inc(Count);
  Check('a for loop to 3', Count, 3);
  Value := 260;
  Count := 0;
  try
    for B := 250 to Value do
      Inc(Count);
    Inc(Failures);
    WriteLn('a for loop to 260 ran ', Count, ' times');
  except
    on EVariantOverflowError do;
  end;
  { a comparison is one of Variants: nothing is made shorter }
  B := 4;
  Check('260 = 4', Ord(Value = B), 0);
  B := 255;
  Check('260 > 255', Ord(Value > B), 1);
end;

{ 32 bits without a sign arrive as an Integer: an OLE color, an HRESULT }
procedure Bits;
var
  C: Cardinal;
begin
  Value := Integer($80004005);
  Ole := Value;
  C := Value;
  Check('HRESULT', C, $80004005);
  C := Ole;
  Check('HRESULT of an OleVariant', C, $80004005);
end;

procedure Texts;
var
  C: AnsiChar;
  U: WideChar;
begin
  Value := ''; Ole := '';
  C := 'x'; U := 'x';
  C := AnsiChar(Value); U := WideChar(Value);
  Check('an empty text, AnsiChar', Ord(C), 0);
  Check('an empty text, WideChar', Ord(U), 0);
  C := 'x'; U := 'x';
  C := Value; U := Value;
  Check('an empty text assigned, AnsiChar', Ord(C), 0);
  Check('an empty text assigned, WideChar', Ord(U), 0);
  C := 'x'; U := 'x';
  C := Ole; U := Ole;
  Check('an empty OleVariant, AnsiChar', Ord(C), 0);
  Check('an empty OleVariant, WideChar', Ord(U), 0);
  Value := 'Qr';
  C := Value; U := Value;
  Check('AnsiChar', Ord(C), Ord('Q'));
  Check('WideChar', Ord(U), Ord('Q'));
end;

procedure NoNumber;
begin
  Value := Null;
  try
    Convert(0);
    Inc(Failures);
    WriteLn('Null became a Byte');
  except
    on EVariantTypeCastError do;
  end;
  Value := 'x';
  try
    Convert(0);
    Inc(Failures);
    WriteLn('x became a Byte');
  except
    on EVariantTypeCastError do;
  end;
  NullStrictConvert := False;
  Value := Null;
  Check('Null, not strict', Convert(0), 0);
  NullStrictConvert := True;
end;

begin
  Row('7', 7, 7, 7, 7, 7);
  Row('200', Integer(200), 200, Error, 200, 200);
  Row('300', Integer(300), Error, Error, 300, 300);
  Row('-1', Integer(-1), Error, -1, Error, -1);
  Row('-128', Integer(-128), Error, -128, Error, -128);
  Row('-129', Integer(-129), Error, Error, Error, -129);
  Row('32768', Integer(32768), Error, Error, 32768, Error);
  Row('70000', Integer(70000), Error, Error, Error, Error);
  Row('Word 65535', Word(65535), Error, Error, 65535, Error);
  Row('ShortInt -1', ShortInt(-1), Error, -1, Error, -1);
  Row('Cardinal', Cardinal($FFFFFFFF), Error, Error, Error, Error);
  Row('Int64 5e9', Int64(5000000000), Error, Error, Error, Error);
  Row('Int64 255', Int64(255), 255, Error, 255, 255);
  Row('Double 2.5', Double(2.5), 2, 2, 2, 2);
  Row('Double 255.5', Double(255.5), Error, Error, 256, 256);
  Row('Currency 300', Currency(300), Error, Error, 300, 300);
  Row('text 200', '200', 200, Error, 200, 200);
  Row('text 256', '256', Error, Error, 256, 256);
  Row('True', True, 255, -1, 65535, -1);
  Row('Unassigned', Unassigned, 0, 0, 0, 0);

  Casts('300', Integer(300), 44, 44, 300, 300);
  Casts('-1', Integer(-1), 255, -1, 65535, -1);
  Casts('70000', Integer(70000), 112, 112, 4464, 4464);
  Casts('text 256', '256', 0, 0, 256, 256);
  Casts('Double 300.7', Double(300.7), 45, 45, 301, 301);
  Casts('Int64 5e9', Int64(5000000000), Error, Error, Error, Error);
  Casts('True', True, 255, -1, 65535, -1);

  Kinds('1', 1, 1, 1, 1);
  Kinds('3', 3, 3, Error, 3);
  Kinds('4', 4, Error, Error, 4);
  Kinds('-1', -1, Error, Error, -1);
  Kinds('-3', -3, Error, Error, Error);
  Kinds('300', 300, Error, Error, 300);
  Kinds('301', 301, Error, Error, Error);
  Kinds('5e9', Int64(5000000000), Error, Error, Error);
  Kinds('text 2', '2', 2, 2, 2);
  Value := 3;
  Check('TKind(3)', Convert(44), 3);
  Value := Int64(5000000000);
  Check('TKind(5e9)', Convert(44), Error);

  Value := 90;
  Check('a percentage', Convert(13), 90);
  Value := 300;
  Check('300 percent', Convert(13), Error);
  Value := -3;
  Check('a signed range', Convert(14), -3);
  Value := 2026;
  Check('a year', Convert(15), 2026);
  Value := 70000;
  Check('the year 70000', Convert(15), Error);

  References;
  Loops;
  Bits;
  Texts;
  NoNumber;
  if Failures <> 0 then
    Halt(1);
  WriteLn('VARIANT_NARROW_OK');
end.
