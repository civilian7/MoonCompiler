program currency_const;
{ Constant expressions of Currency constants, in declarations and in code. A
  product with an integer constant was the scaled value taken as an integer
  (Currency(3) * 2 was 60000), and a Currency constant could not be the value
  of a typed constant. All values are those of Delphi 13 Win64. }
{$mode unleashed}
uses SysUtils;
type
  TRec = record
    A: Currency;
    B: Double;
  end;
const
  Three = Currency(3);
  Product = Three * 2;
  Mixed: Double = Currency(1) * 0.03545;
  Plain: Double = Currency(1.5);
  Sum: Double = Currency(3) + 2;
  Chain: Double = 3 * Currency(2) - 1;
  Quotient: Double = Currency(1) / 3;
  Ratio: Double = Currency(1) / Currency(3);
  Back: Currency = Currency(1) / 3 * 3;
  Twice: Currency = Currency(3) * 2;
  Square: Currency = Currency(1.5) * Currency(1.5);
  Negative: Currency = -Currency(1.5);
  Small: Single = Currency(2.5);
  Rec: TRec = (A: Currency(1.25); B: Currency(1.25));
  List: array[0..1] of Currency = (Currency(7), Currency(7) / 2);
var
  Global: Currency = Currency(7) * 3;

procedure D(AValue: Double);
begin
  Write(' ', AValue:0:12);
end;

procedure C(AValue: Currency);
begin
  Write(' ', AValue:0:4);
end;

procedure Q(A: Currency = Currency(3) * 2; B: Double = Currency(3) / 2);
begin
  C(A); D(B); WriteLn;
end;

begin
  D(Mixed); D(Plain); D(Sum); D(Chain); WriteLn;
  D(Quotient); D(Ratio); C(Back); WriteLn;
  C(Product); C(Twice); C(Square); C(Negative); D(Small); WriteLn;
  C(Rec.A); D(Rec.B); C(List[0]); C(List[1]); C(Global); WriteLn;
  Q;
  C(Currency(3) * 2); C(2 * Currency(3)); D(Currency(1) * Currency(1.5)); C(-Currency(2.5));
  C(Currency(2) * 3 + 1); WriteLn;
  C(Currency(1.2345) * Currency(2.3456)); C(Currency(-1.2345) * Currency(2.3456)); WriteLn;
  var Value: Currency := Product;
  Value := Value * Product;
  C(Value); C(Currency(7) / 2); WriteLn;
  WriteLn(Currency(3) * 2 > 100, ' ', Currency(3) * 2 = 6, ' ', Trunc(Currency(3) * 2));
end.
