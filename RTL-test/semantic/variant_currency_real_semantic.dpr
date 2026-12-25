program variant_currency_real_semantic;

{$APPTYPE CONSOLE}

{$ifdef FPC}
  {$mode delphi}
{$endif}

{ %TARGET=win64 }

{ Semantic pin for a Currency Variant next to a floating-point Variant, all
  expectations DCC64-measured (Delphi 13):

  - a floating-point Variant becomes a Currency as the exact value of the
    number times 10000, rounded to nearest, ties to even: the Double 0.00005
    is 0.0001 and 0.03545 is 0.0355, where the assignment of a Double
    variable gives 0 and 0.0354;
  - addition, subtraction and the comparisons convert the other operand to
    Currency first (1000000 + 0.03545 = 1000000.0355, 0.0001 = 0.00006);
  - multiplication and Currency / real are computed in double and rounded
    once (1000000 * 0.03545 = 35450, 100 * 0.07125 = 7.125);
  - real / Currency is a varDouble: the left operand as a Currency, divided
    unrounded (0.03545 / 1000000 = 3.55E-8), EZeroDivide for zero.

  The operand rows are (Currency, other); each row runs with the other
  operand as a Double and as a Single.  A result is its VarType and its value:
  the scaled Int64 of a Currency, the bits of a Double, 0 or 1 of a Boolean;
  -2 stands for EZeroDivide.

  Win64 only: the conversion is that of the integer-backed Currency. }

uses
  {$ifdef FPC}
  mormot.core.fpcx64mm,
  {$endif}
  SysUtils, Variants;

const
  OpCount = 16;
  RowCount = 24;
  ConvCount = 14;
  { in place of a VarType: the operation raised EZeroDivide }
  ZeroDivideRaised = -2;
  OpNames: array[0..OpCount - 1] of string = ('C + O', 'O + C', 'C - O', 'O - C', 'C * O', 'O * C', 'C / O', 'O / C', 'C = O', 'C <> O', 'C < O', 'C > O', 'C <= O', 'C >= O', 'O = C', 'O < C');

type
  TExpected = record
    VType: Integer;
    Value: Int64;
  end;
  TRow = array[0..OpCount - 1] of TExpected;

var
  Fails: Integer = 0;

procedure Fail(const Msg: string);
begin
  Inc(Fails);
  WriteLn('FAIL ', Msg);
end;

function Observed(const V: Variant; out Value: Int64): Integer;
begin
  Result := VarType(V);
  case Result of
    varCurrency, varDouble: Value := TVarData(V).VInt64;
    varBoolean: Value := Ord(Boolean(V));
  else
    Value := -1;
  end;
end;

function Apply(const VC, VO: Variant; Op: Integer): Variant;
begin
  case Op of
    0: Result := VC + VO;
    1: Result := VO + VC;
    2: Result := VC - VO;
    3: Result := VO - VC;
    4: Result := VC * VO;
    5: Result := VO * VC;
    6: Result := VC / VO;
    7: Result := VO / VC;
    8: Result := VC = VO;
    9: Result := VC <> VO;
    10: Result := VC < VO;
    11: Result := VC > VO;
    12: Result := VC <= VO;
    13: Result := VC >= VO;
    14: Result := VO = VC;
    15: Result := VO < VC;
  end;
end;

const
  ExpectedDouble: array[0..RowCount - 1] of TRow = (
    ((VType: 6; Value: 10000000355), (VType: 6; Value: 10000000355), (VType: 6; Value: 9999999645),
     (VType: 6; Value: -9999999645), (VType: 6; Value: 354500000), (VType: 6; Value: 354500000),
     (VType: 6; Value: 282087447109), (VType: 5; Value: 4495453436812924429), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 5003), (VType: 6; Value: 5003), (VType: 6; Value: -4997),
     (VType: 6; Value: 4997), (VType: 6; Value: 2), (VType: 6; Value: 2), (VType: 6; Value: 6),
     (VType: 5; Value: 4655044892964858539), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 5005), (VType: 6; Value: 5005), (VType: 6; Value: -4995),
     (VType: 6; Value: 4995), (VType: 6; Value: 2), (VType: 6; Value: 2), (VType: 6; Value: 10),
     (VType: 5; Value: 4652007308841189376), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 1400), (VType: 6; Value: 1400), (VType: 6; Value: 0), (VType: 6; Value: 0),
     (VType: 6; Value: 49), (VType: 6; Value: 49), (VType: 6; Value: 10000),
     (VType: 5; Value: 4607182418800017408), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0)),
    ((VType: 6; Value: 2), (VType: 6; Value: 2), (VType: 6; Value: 0), (VType: 6; Value: 0),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 16667),
     (VType: 5; Value: 4607182418800017408), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0)),
    ((VType: 6; Value: 2), (VType: 6; Value: 2), (VType: 6; Value: 0), (VType: 6; Value: 0),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 20000),
     (VType: 5; Value: 4607182418800017408), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0)),
    ((VType: 6; Value: 3), (VType: 6; Value: 3), (VType: 6; Value: 1), (VType: 6; Value: -1),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 40000),
     (VType: 5; Value: 4602678819172646912), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 3), (VType: 6; Value: 3), (VType: 6; Value: 1), (VType: 6; Value: -1),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 13333),
     (VType: 5; Value: 4602678819172646912), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 4997), (VType: 6; Value: 4997), (VType: 6; Value: -5003),
     (VType: 6; Value: 5003), (VType: 6; Value: -2), (VType: 6; Value: -2), (VType: 6; Value: -6),
     (VType: 5; Value: -4568327143889917269), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 12349011), (VType: 6; Value: 12349011), (VType: 6; Value: 12342345),
     (VType: 6; Value: -12342345), (VType: 6; Value: 4115185), (VType: 6; Value: 4115185),
     (VType: 6; Value: 37037404), (VType: 5; Value: 4553615746890382655), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 1000712), (VType: 6; Value: 1000712), (VType: 6; Value: 999288),
     (VType: 6; Value: -999288), (VType: 6; Value: 71250), (VType: 6; Value: 71250),
     (VType: 6; Value: 14035088), (VType: 5; Value: 4559706264161812056), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 1000000), (VType: 6; Value: 1000000), (VType: 6; Value: 1000000),
     (VType: 6; Value: -1000000), (VType: 6; Value: 10), (VType: 6; Value: 10),
     (VType: 6; Value: 100000000000), (VType: 5; Value: 0), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 709000000), (VType: 6; Value: 709000000), (VType: 6; Value: 0),
     (VType: 6; Value: 0), (VType: 6; Value: 12567025000000), (VType: 6; Value: 12567025000000),
     (VType: 6; Value: 10000), (VType: 5; Value: 4607182418800017408), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0)),
    ((VType: 6; Value: 50000), (VType: 6; Value: 50000), (VType: 6; Value: -10000),
     (VType: 6; Value: 10000), (VType: 6; Value: 60000), (VType: 6; Value: 60000),
     (VType: 6; Value: 6667), (VType: 5; Value: 4609434218613702656), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 105000), (VType: 6; Value: 105000), (VType: 6; Value: 45000),
     (VType: 6; Value: -45000), (VType: 6; Value: 225000), (VType: 6; Value: 225000),
     (VType: 6; Value: 25000), (VType: 5; Value: 4600877379321698714), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 10000), (VType: 6; Value: 10000), (VType: 6; Value: 0), (VType: 6; Value: 0),
     (VType: 6; Value: 2500), (VType: 6; Value: 2500), (VType: 6; Value: 10000),
     (VType: 5; Value: 4607182418800017408), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0)),
    ((VType: 6; Value: 1234567890134456), (VType: 6; Value: 1234567890134456),
     (VType: 6; Value: 1234567890112456), (VType: 6; Value: -1234567890112456),
     (VType: 6; Value: 1358024679135802), (VType: 6; Value: 1358024679135802),
     (VType: 6; Value: 1122334445566778), (VType: 5; Value: 4441560655884590139),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: -12370678), (VType: 6; Value: -12370678), (VType: 6; Value: -12320678),
     (VType: 6; Value: 12320678), (VType: 6; Value: 30864195), (VType: 6; Value: 30864195),
     (VType: 6; Value: 4938271), (VType: 5; Value: 4566815755002855441), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 3), (VType: 6; Value: 3), (VType: 6; Value: -3), (VType: 6; Value: 3),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: -2; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 3), (VType: 6; Value: 3), (VType: 6; Value: -3), (VType: 6; Value: 3),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: -2; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: -1), (VType: 6; Value: -1), (VType: 6; Value: 1), (VType: 6; Value: -1),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: -2; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 200725), (VType: 6; Value: 200725), (VType: 6; Value: 199075),
     (VType: 6; Value: -199075), (VType: 6; Value: 16492), (VType: 6; Value: 16492),
     (VType: 6; Value: 2423030), (VType: 5; Value: 4571408202450334514), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 40000), (VType: 6; Value: 40000), (VType: 6; Value: -20000),
     (VType: 6; Value: 20000), (VType: 6; Value: 30000), (VType: 6; Value: 30000),
     (VType: 6; Value: 3333), (VType: 5; Value: 4613937818241073152), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 100000001), (VType: 6; Value: 100000001), (VType: 6; Value: -99999999),
     (VType: 6; Value: 99999999), (VType: 6; Value: 10000), (VType: 6; Value: 10000),
     (VType: 6; Value: 0), (VType: 5; Value: 4726483295884279808), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0))
  );

const
  ExpectedSingle: array[0..RowCount - 1] of TRow = (
    ((VType: 6; Value: 10000000355), (VType: 6; Value: 10000000355), (VType: 6; Value: 9999999645),
     (VType: 6; Value: -9999999645), (VType: 6; Value: 354500003), (VType: 6; Value: 354500003),
     (VType: 6; Value: 282087444595), (VType: 5; Value: 4495453436812924429), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 5003), (VType: 6; Value: 5003), (VType: 6; Value: -4997),
     (VType: 6; Value: 4997), (VType: 6; Value: 2), (VType: 6; Value: 2), (VType: 6; Value: 6),
     (VType: 5; Value: 4655044892964858539), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 5005), (VType: 6; Value: 5005), (VType: 6; Value: -4995),
     (VType: 6; Value: 4995), (VType: 6; Value: 2), (VType: 6; Value: 2), (VType: 6; Value: 10),
     (VType: 5; Value: 4652007308841189376), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 1400), (VType: 6; Value: 1400), (VType: 6; Value: 0), (VType: 6; Value: 0),
     (VType: 6; Value: 49), (VType: 6; Value: 49), (VType: 6; Value: 10000),
     (VType: 5; Value: 4607182418800017408), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0)),
    ((VType: 6; Value: 2), (VType: 6; Value: 2), (VType: 6; Value: 0), (VType: 6; Value: 0),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 16667),
     (VType: 5; Value: 4607182418800017408), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0)),
    ((VType: 6; Value: 1), (VType: 6; Value: 1), (VType: 6; Value: 1), (VType: 6; Value: -1),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 20000), (VType: 5; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 2), (VType: 6; Value: 2), (VType: 6; Value: 2), (VType: 6; Value: -2),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 40000), (VType: 5; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 4), (VType: 6; Value: 4), (VType: 6; Value: 0), (VType: 6; Value: 0),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 13333),
     (VType: 5; Value: 4607182418800017408), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0)),
    ((VType: 6; Value: 4997), (VType: 6; Value: 4997), (VType: 6; Value: -5003),
     (VType: 6; Value: 5003), (VType: 6; Value: -2), (VType: 6; Value: -2), (VType: 6; Value: -6),
     (VType: 5; Value: -4568327143889917269), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 12349011), (VType: 6; Value: 12349011), (VType: 6; Value: 12342345),
     (VType: 6; Value: -12342345), (VType: 6; Value: 4115185), (VType: 6; Value: 4115185),
     (VType: 6; Value: 37037404), (VType: 5; Value: 4553615746890382655), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 1000712), (VType: 6; Value: 1000712), (VType: 6; Value: 999288),
     (VType: 6; Value: -999288), (VType: 6; Value: 71250), (VType: 6; Value: 71250),
     (VType: 6; Value: 14035088), (VType: 5; Value: 4559706264161812056), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 1000000), (VType: 6; Value: 1000000), (VType: 6; Value: 1000000),
     (VType: 6; Value: -1000000), (VType: 6; Value: 10), (VType: 6; Value: 10),
     (VType: 6; Value: 100000002526), (VType: 5; Value: 0), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 709000000), (VType: 6; Value: 709000000), (VType: 6; Value: 0),
     (VType: 6; Value: 0), (VType: 6; Value: 12567025000000), (VType: 6; Value: 12567025000000),
     (VType: 6; Value: 10000), (VType: 5; Value: 4607182418800017408), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0)),
    ((VType: 6; Value: 50000), (VType: 6; Value: 50000), (VType: 6; Value: -10000),
     (VType: 6; Value: 10000), (VType: 6; Value: 60000), (VType: 6; Value: 60000),
     (VType: 6; Value: 6667), (VType: 5; Value: 4609434218613702656), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 105000), (VType: 6; Value: 105000), (VType: 6; Value: 45000),
     (VType: 6; Value: -45000), (VType: 6; Value: 225000), (VType: 6; Value: 225000),
     (VType: 6; Value: 25000), (VType: 5; Value: 4600877379321698714), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 10000), (VType: 6; Value: 10000), (VType: 6; Value: 0), (VType: 6; Value: 0),
     (VType: 6; Value: 2500), (VType: 6; Value: 2500), (VType: 6; Value: 10000),
     (VType: 5; Value: 4607182418800017408), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 1),
     (VType: 11; Value: 1), (VType: 11; Value: 0)),
    ((VType: 6; Value: 1234567890134456), (VType: 6; Value: 1234567890134456),
     (VType: 6; Value: 1234567890112456), (VType: 6; Value: -1234567890112456),
     (VType: 6; Value: 1358024708570194), (VType: 6; Value: 1358024708570194),
     (VType: 6; Value: 1122334421240835), (VType: 5; Value: 4441560655884590139),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: -12370678), (VType: 6; Value: -12370678), (VType: 6; Value: -12320678),
     (VType: 6; Value: 12320678), (VType: 6; Value: 30864195), (VType: 6; Value: 30864195),
     (VType: 6; Value: 4938271), (VType: 5; Value: 4566815755002855441), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 3), (VType: 6; Value: 3), (VType: 6; Value: -3), (VType: 6; Value: 3),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: -2; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 3), (VType: 6; Value: 3), (VType: 6; Value: -3), (VType: 6; Value: 3),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: -2; Value: 0),
     (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 0),
     (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: 6; Value: 0), (VType: -2; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0)),
    ((VType: 6; Value: 200725), (VType: 6; Value: 200725), (VType: 6; Value: 199075),
     (VType: 6; Value: -199075), (VType: 6; Value: 16492), (VType: 6; Value: 16492),
     (VType: 6; Value: 2423030), (VType: 5; Value: 4571408202450334514), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1)),
    ((VType: 6; Value: 40000), (VType: 6; Value: 40000), (VType: 6; Value: -20000),
     (VType: 6; Value: 20000), (VType: 6; Value: 30000), (VType: 6; Value: 30000),
     (VType: 6; Value: 3333), (VType: 5; Value: 4613937818241073152), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0)),
    ((VType: 6; Value: 100000001), (VType: 6; Value: 100000001), (VType: 6; Value: -99999999),
     (VType: 6; Value: 99999999), (VType: 6; Value: 10000), (VType: 6; Value: 10000),
     (VType: 6; Value: 0), (VType: 5; Value: 4726483295884279808), (VType: 11; Value: 0),
     (VType: 11; Value: 1), (VType: 11; Value: 1), (VType: 11; Value: 0), (VType: 11; Value: 1),
     (VType: 11; Value: 0), (VType: 11; Value: 0), (VType: 11; Value: 0))
  );

  { a Double converted to Currency: by assignment of the variable, and through a Variant }
  ExpectedConv: array[0..ConvCount - 1, 0..1] of Int64 = (
    (0, 1),
    (354, 355),
    (1, 1),
    (2, 3),
    (4, 3),
    (4, 4),
    (0, -1),
    (-4, -3),
    (6, 6),
    (26750, 26750),
    (12345678, 12345678),
    (-2, -3),
    (0, 0),
    (9223372036854769664, 9223372036854770000));

procedure Row(N: Integer; C: Currency; D: Double; IsSingle: Boolean);
var
  VC, VO, VR: Variant;
  S: Single;
  Op, T: Integer;
  Value: Int64;
begin
  VC := C;
  if IsSingle then
  begin
    S := D;
    VO := S;
  end
  else
    VO := D;
  for Op := 0 to OpCount - 1 do
  begin
    try
      VR := Apply(VC, VO, Op);
      T := Observed(VR, Value);
    except
      on EZeroDivide do
      begin
        T := ZeroDivideRaised;
        Value := 0;
      end;
    end;
    if IsSingle then
    begin
      if (T <> ExpectedSingle[N][Op].VType) or (Value <> ExpectedSingle[N][Op].Value) then
        Fail(Format('row %d Single %s: type %d value %d, expected type %d value %d',
          [N, OpNames[Op], T, Value, ExpectedSingle[N][Op].VType, ExpectedSingle[N][Op].Value]));
    end
    else if (T <> ExpectedDouble[N][Op].VType) or (Value <> ExpectedDouble[N][Op].Value) then
      Fail(Format('row %d Double %s: type %d value %d, expected type %d value %d',
        [N, OpNames[Op], T, Value, ExpectedDouble[N][Op].VType, ExpectedDouble[N][Op].Value]));
  end;
end;

procedure Conv(N: Integer; D: Double);
var
  V, W: Variant;
  Direct, Through, Cast: Currency;
begin
  V := D;
  Direct := D;
  Through := V;
  W := VarAsType(V, varCurrency);
  Cast := W;
  if PInt64(@Direct)^ <> ExpectedConv[N, 0] then
    Fail(Format('conversion %d: assignment gives %d, expected %d', [N, PInt64(@Direct)^, ExpectedConv[N, 0]]));
  if PInt64(@Through)^ <> ExpectedConv[N, 1] then
    Fail(Format('conversion %d: Variant gives %d, expected %d', [N, PInt64(@Through)^, ExpectedConv[N, 1]]));
  if (VarType(W) <> varCurrency) or (PInt64(@Cast)^ <> ExpectedConv[N, 1]) then
    Fail(Format('conversion %d: VarAsType gives %d', [N, PInt64(@Cast)^]));
end;

procedure ZeroDivide;
var
  VC, VO, VR: Variant;
  C: Currency;
  D: Double;
  Raised: Boolean;
begin
  C := 0;
  D := 1.5;
  VC := C;
  VO := D;
  Raised := False;
  try
    VR := VO / VC;
  except
    on EZeroDivide do
      Raised := True;
  end;
  if not Raised then
    Fail('real / zero Currency must raise EZeroDivide');
end;

{ The range of Currency, and a number divided by a large Currency: out of range
  is EVariantOverflowError (the largest Double is 922337203685477.5, the largest
  whole number 922337203685477), a date converts as a Double does, and the Double
  quotient is the exact quotient of the two scaled values rounded once. }
procedure Limit(const Id: string; const V: Variant; Op: Integer; Overflow: Boolean; ExpectedType: Integer;
  ExpectedValue: Int64);
var
  CV, R: Variant;
  C: Currency;
  T: Integer;
  Value: Int64;
  Raised: Boolean;
begin
  C := 1.5;
  CV := C;
  Raised := False;
  T := 0;
  Value := 0;
  try
    case Op of
      0:
        begin
          C := V;
          T := varCurrency;
          Value := PInt64(@C)^;
        end;
      1:
        begin
          R := CV + V;
          T := Observed(R, Value);
        end;
      2:
        begin
          R := V - CV;
          T := Observed(R, Value);
        end;
      3:
        begin
          T := varBoolean;
          Value := Ord(Boolean(V > CV));
        end;
      4:
        begin
          R := V / CV;
          T := Observed(R, Value);
        end;
    end;
  except
    on EVariantOverflowError do
      Raised := True;
  end;
  if Raised <> Overflow then
    Fail(Format('limit %s: overflow %d, expected %d', [Id, Ord(Raised), Ord(Overflow)]))
  else if not Raised and ((T <> ExpectedType) or (Value <> ExpectedValue)) then
    Fail(Format('limit %s: type %d value %d, expected type %d value %d', [Id, T, Value, ExpectedType, ExpectedValue]));
end;

procedure Limits;
var
  D: Double;
  S: Single;
  I: Int64;
  Q: UInt64;
  DT: TDateTime;
begin
  D := 1e15; Limit('d1e15 C := V', D, 0, True, 0, 0);
  D := -1e15; Limit('d-1e15 C := V', D, 0, True, 0, 0);
  D := 922337203685477.5; Limit('dmax C := V', D, 0, False, 6, 9223372036854775000);
  D := 922337203685477.625; Limit('dmax+ C := V', D, 0, True, 0, 0);
  D := -922337203685477.625; Limit('dmin- C := V', D, 0, True, 0, 0);
  D := 922337203685477.0; Limit('d477 C := V', D, 0, False, 6, 9223372036854770000);
  D := 1e300; Limit('d1e300 C := V', D, 0, True, 0, 0);
  I := 922337203685477; Limit('i477 C := V', I, 0, False, 6, 9223372036854770000);
  I := 922337203685478; Limit('i478 C := V', I, 0, True, 0, 0);
  I := -922337203685477; Limit('i-477 C := V', I, 0, False, 6, -9223372036854770000);
  I := -922337203685478; Limit('i-478 C := V', I, 0, True, 0, 0);
  I := High(Int64); Limit('imax C := V', I, 0, True, 0, 0);
  Q := 922337203685477; Limit('q477 C := V', Q, 0, False, 6, 9223372036854770000);
  Q := 922337203685478; Limit('q478 C := V', Q, 0, True, 0, 0);
  Q := High(UInt64); Limit('qmax C := V', Q, 0, True, 0, 0);
  DT := 0.00005; Limit('date5 C := V', DT, 0, False, 6, 1);
  DT := 0.03545; Limit('date3545 C := V', DT, 0, False, 6, 355);
  DT := 45000.00025; Limit('date45000 C := V', DT, 0, False, 6, 450000002);
  DT := 1e15; Limit('date1e15 C := V', DT, 0, True, 0, 0);
  S := 0.00005; Limit('single5 C := V', S, 0, False, 6, 0);
  S := 1e20; Limit('single1e20 C := V', S, 0, True, 0, 0);
  D := 1e15; Limit('d1e15 CV + V', D, 1, True, 0, 0);
  D := -1e15; Limit('d-1e15 CV + V', D, 1, True, 0, 0);
  D := 922337203685477.5; Limit('dmax CV + V', D, 1, False, 6, -9223372036854761616);
  D := 922337203685477.625; Limit('dmax+ CV + V', D, 1, True, 0, 0);
  D := -922337203685477.625; Limit('dmin- CV + V', D, 1, True, 0, 0);
  D := 922337203685477.0; Limit('d477 CV + V', D, 1, False, 6, -9223372036854766616);
  D := 1e300; Limit('d1e300 CV + V', D, 1, True, 0, 0);
  I := 922337203685477; Limit('i477 CV + V', I, 1, False, 6, -9223372036854766616);
  I := 922337203685478; Limit('i478 CV + V', I, 1, True, 0, 0);
  I := -922337203685477; Limit('i-477 CV + V', I, 1, False, 6, -9223372036854755000);
  I := -922337203685478; Limit('i-478 CV + V', I, 1, True, 0, 0);
  I := High(Int64); Limit('imax CV + V', I, 1, True, 0, 0);
  Q := 922337203685477; Limit('q477 CV + V', Q, 1, False, 6, -9223372036854766616);
  Q := 922337203685478; Limit('q478 CV + V', Q, 1, True, 0, 0);
  Q := High(UInt64); Limit('qmax CV + V', Q, 1, True, 0, 0);
  S := 0.00005; Limit('single5 CV + V', S, 1, False, 6, 15000);
  S := 1e20; Limit('single1e20 CV + V', S, 1, True, 0, 0);
  D := 1e15; Limit('d1e15 V - CV', D, 2, True, 0, 0);
  D := -1e15; Limit('d-1e15 V - CV', D, 2, True, 0, 0);
  D := 922337203685477.5; Limit('dmax V - CV', D, 2, False, 6, 9223372036854760000);
  D := 922337203685477.625; Limit('dmax+ V - CV', D, 2, True, 0, 0);
  D := -922337203685477.625; Limit('dmin- V - CV', D, 2, True, 0, 0);
  D := 922337203685477.0; Limit('d477 V - CV', D, 2, False, 6, 9223372036854755000);
  D := 1e300; Limit('d1e300 V - CV', D, 2, True, 0, 0);
  I := 922337203685477; Limit('i477 V - CV', I, 2, False, 6, 9223372036854755000);
  I := 922337203685478; Limit('i478 V - CV', I, 2, True, 0, 0);
  I := -922337203685477; Limit('i-477 V - CV', I, 2, False, 6, 9223372036854766616);
  I := -922337203685478; Limit('i-478 V - CV', I, 2, True, 0, 0);
  I := High(Int64); Limit('imax V - CV', I, 2, True, 0, 0);
  Q := 922337203685477; Limit('q477 V - CV', Q, 2, False, 6, 9223372036854755000);
  Q := 922337203685478; Limit('q478 V - CV', Q, 2, True, 0, 0);
  Q := High(UInt64); Limit('qmax V - CV', Q, 2, True, 0, 0);
  S := 0.00005; Limit('single5 V - CV', S, 2, False, 6, -15000);
  S := 1e20; Limit('single1e20 V - CV', S, 2, True, 0, 0);
  D := 1e15; Limit('d1e15 V > CV', D, 3, True, 0, 0);
  D := -1e15; Limit('d-1e15 V > CV', D, 3, True, 0, 0);
  D := 922337203685477.5; Limit('dmax V > CV', D, 3, False, 11, 1);
  D := 922337203685477.625; Limit('dmax+ V > CV', D, 3, True, 0, 0);
  D := -922337203685477.625; Limit('dmin- V > CV', D, 3, True, 0, 0);
  D := 922337203685477.0; Limit('d477 V > CV', D, 3, False, 11, 1);
  D := 1e300; Limit('d1e300 V > CV', D, 3, True, 0, 0);
  I := 922337203685477; Limit('i477 V > CV', I, 3, False, 11, 1);
  I := 922337203685478; Limit('i478 V > CV', I, 3, True, 0, 0);
  I := -922337203685477; Limit('i-477 V > CV', I, 3, False, 11, 0);
  I := -922337203685478; Limit('i-478 V > CV', I, 3, True, 0, 0);
  I := High(Int64); Limit('imax V > CV', I, 3, True, 0, 0);
  Q := 922337203685477; Limit('q477 V > CV', Q, 3, False, 11, 1);
  Q := 922337203685478; Limit('q478 V > CV', Q, 3, True, 0, 0);
  Q := High(UInt64); Limit('qmax V > CV', Q, 3, True, 0, 0);
  DT := 0.00005; Limit('date5 V > CV', DT, 3, False, 11, 0);
  DT := 0.03545; Limit('date3545 V > CV', DT, 3, False, 11, 0);
  DT := 45000.00025; Limit('date45000 V > CV', DT, 3, False, 11, 1);
  S := 0.00005; Limit('single5 V > CV', S, 3, False, 11, 0);
  S := 1e20; Limit('single1e20 V > CV', S, 3, True, 0, 0);
  D := 1e15; Limit('d1e15 V / CV', D, 4, True, 0, 0);
  D := -1e15; Limit('d-1e15 V / CV', D, 4, True, 0, 0);
  D := 922337203685477.5; Limit('dmax V / CV', D, 4, False, 5, 4828274332666790429);
  D := 922337203685477.625; Limit('dmax+ V / CV', D, 4, True, 0, 0);
  D := -922337203685477.625; Limit('dmin- V / CV', D, 4, True, 0, 0);
  D := 922337203685477.0; Limit('d477 V / CV', D, 4, False, 5, 4828274332666790427);
  D := 1e300; Limit('d1e300 V / CV', D, 4, True, 0, 0);
  I := 922337203685477; Limit('i477 V / CV', I, 4, False, 5, 4828274332666790427);
  I := 922337203685478; Limit('i478 V / CV', I, 4, True, 0, 0);
  I := -922337203685477; Limit('i-477 V / CV', I, 4, False, 5, -4395097704187985381);
  I := -922337203685478; Limit('i-478 V / CV', I, 4, True, 0, 0);
  I := High(Int64); Limit('imax V / CV', I, 4, True, 0, 0);
  Q := 922337203685477; Limit('q477 V / CV', Q, 4, False, 5, 4828274332666790427);
  Q := 922337203685478; Limit('q478 V / CV', Q, 4, True, 0, 0);
  Q := High(UInt64); Limit('qmax V / CV', Q, 4, True, 0, 0);
  DT := 0.00005; Limit('date5 V / CV', DT, 4, False, 5, 4540043956515078686);
  DT := 0.03545; Limit('date3545 V / CV', DT, 4, False, 5, 4582469065964809391);
  DT := 45000.00025; Limit('date45000 V / CV', DT, 4, False, 5, 4673975551209966840);
  DT := 1e15; Limit('date1e15 V / CV', DT, 4, False, 5, 4828688534247134549);
  S := 0.00005; Limit('single5 V / CV', S, 4, False, 5, 0);
  S := 1e20; Limit('single1e20 V / CV', S, 4, True, 0, 0);
end;

begin
  Row(0, 1000000, 0.03545, False);
  Row(0, 1000000, 0.03545, True);
  Row(1, 0.0003, 0.5, False);
  Row(1, 0.0003, 0.5, True);
  Row(2, 0.0005, 0.5, False);
  Row(2, 0.0005, 0.5, True);
  Row(3, 0.07, 0.07, False);
  Row(3, 0.07, 0.07, True);
  Row(4, 0.0001, 0.00006, False);
  Row(4, 0.0001, 0.00006, True);
  Row(5, 0.0001, 0.00005, False);
  Row(5, 0.0001, 0.00005, True);
  Row(6, 0.0002, 0.00005, False);
  Row(6, 0.0002, 0.00005, True);
  Row(7, 0.0002, 0.00015, False);
  Row(7, 0.0002, 0.00015, True);
  Row(8, -0.0003, 0.5, False);
  Row(8, -0.0003, 0.5, True);
  Row(9, 1234.5678, 0.33333, False);
  Row(9, 1234.5678, 0.33333, True);
  Row(10, 100, 0.07125, False);
  Row(10, 100, 0.07125, True);
  Row(11, 100, 0.00001, False);
  Row(11, 100, 0.00001, True);
  Row(12, 35450, 35450, False);
  Row(12, 35450, 35450, True);
  Row(13, 2, 3, False);
  Row(13, 2, 3, True);
  Row(14, 7.5, 3, False);
  Row(14, 7.5, 3, True);
  Row(15, 0.5, 0.5, False);
  Row(15, 0.5, 0.5, True);
  Row(16, 123456789012.3456, 1.1, False);
  Row(16, 123456789012.3456, 1.1, True);
  Row(17, -1234.5678, -2.5, False);
  Row(17, -1234.5678, -2.5, True);
  Row(18, 0, 0.00025, False);
  Row(18, 0, 0.00025, True);
  Row(19, 0, 0.00035, False);
  Row(19, 0, 0.00035, True);
  Row(20, 0, -0.00005, False);
  Row(20, 0, -0.00005, True);
  Row(21, 19.99, 0.0825, False);
  Row(21, 19.99, 0.0825, True);
  Row(22, 1, 3, False);
  Row(22, 1, 3, True);
  Row(23, 0.0001, 10000, False);
  Row(23, 0.0001, 10000, True);
  Conv(0, 0.00005);
  Conv(1, 0.03545);
  Conv(2, 0.00015);
  Conv(3, 0.00025);
  Conv(4, 0.00035);
  Conv(5, 0.00045);
  Conv(6, -0.00005);
  Conv(7, -0.00035);
  Conv(8, 0.00065);
  Conv(9, 2.675);
  Conv(10, 1234.56785);
  Conv(11, -0.00025);
  Conv(12, 1E-10);
  Conv(13, 922337203685477.0);
  ZeroDivide;
  Limits;
  if Fails <> 0 then
    Halt(1);
  WriteLn('VARIANT_CURRENCY_REAL_OK');
end.
