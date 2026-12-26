{ The number type of an if, case, match or try expression: a type that holds
  every value of all branches exactly, whatever their order. Built with -Sew:
  none of these may warn. }
program branch_number_type;

{$mode unleashed}

uses SysUtils;

procedure P(const A: ShortInt); overload; begin Write('ShortInt '); end;
procedure P(const A: SmallInt); overload; begin Write('SmallInt '); end;
procedure P(const A: Integer); overload; begin Write('Integer '); end;
procedure P(const A: Int64); overload; begin Write('Int64 '); end;
procedure P(const A: UInt64); overload; begin Write('UInt64 '); end;
procedure P(const A: Single); overload; begin Write('Single '); end;
procedure P(const A: Double); overload; begin Write('Double '); end;
procedure P(const A: Currency); overload; begin Write('Currency '); end;

type
  TSmall = 1..10;

var
  B: Boolean;
  I8: ShortInt = -8; U8: Byte = 200; I16: SmallInt = -16; U16: Word = 60000;
  N: Integer = 7; U32: Cardinal = 4000000000; I64: Int64 = 900719925474; Sub: TSmall = 7;
  Sgl: Single = 0.5; Dbl: Double = 0.1234567; Cur: Currency = 12.3456;
  Big: Currency = 922337203685477.5807;
  Amount: Currency; Real: Double;

function Money: Currency;
begin
  Result := if B then 0 else Big;
end;

procedure Show(const A: Currency);
begin
  Write(CurrToStr(A), ' ');
end;

procedure Types;
begin
  P(if B then 0 else Cur); P(if B then Cur else 0);
  P(if B then 5000000000 else Cur); P(if B then Cur else 5000000000);
  P(if B then N else Cur); P(if B then Cur else N);
  P(if B then U32 else Cur); P(if B then Cur else U32);
  WriteLn;
  P(if B then I8 else Cur); P(if B then U8 else Cur); P(if B then I16 else Cur);
  P(if B then U16 else Cur); P(if B then Sub else Cur);
  P(if B then 922337203685477 else Cur); P(if B then Cur else -922337203685477);
  P(if B then Cur else 0.5);
  WriteLn;
  P(if B then 0 else Dbl); P(if B then Dbl else 0); P(if B then N else Dbl); P(if B then Dbl else U32);
  P(if B then 1 shl 60 else Dbl); P(if B then I16 else Sgl); P(if B then Sgl else 1000);
  P(if B then Sgl else Dbl); P(if B then Dbl else Sgl);
  P(if B then 0 else N); P(if B then N else 5000000000); P(if B then 0 else UInt64(I64));
  WriteLn;
end;

procedure Values;
begin
  Amount := if B then 0 else Cur;             Show(Amount);
  Amount := if B then 1000 else Big;          Show(Amount);
  Amount := if B then Big else N;             Show(Amount);
  Amount := if B then N else Big;             Show(Amount);
  Amount := if B then U32 else -Big;          Show(Amount);
  Amount := if B then -922337203685477 else Cur; Show(Amount);
  Show(Money);                                Show(if B then 0 else Cur);
  WriteLn;
  var Found := if B then 1000 else Cur;       Show(Found); P(Found);
  Real := if B then 0 else Cur;               Write(Real:0:4, ' ');
  Show((if B then 1 else Cur) + 1);           Write((if B then 0 else Cur) = Cur, ' ');
  Amount := if B then 0 else if N = 7 then Cur else 5; Show(Amount);
  Amount := if N = 0 then 1 else if B then 2 else Cur; Show(Amount);
  WriteLn;
  Amount := case N of 1: 0; 7: (if B then N else Cur) else 3; Show(Amount);
  Amount := case N of 7: 5; 8: Cur else N;    Show(Amount);
  Amount := match N of 1: 0; 7: Cur; else 5;  Show(Amount);
  Amount := try 0 except Cur;                 Show(Amount);
  Amount := try StrToInt(if B then 'x' else '12') except Cur; Show(Amount);
  { a wider type needs a conversion that says so }
  Amount := if B then Currency(I64) else Cur; Show(Amount); 
  Real := if B then Dbl else Double(Cur);     Write(Real:0:7);
  WriteLn;
end;

begin
  for B := False to True do Types;
  for B := False to True do Values;
end.
