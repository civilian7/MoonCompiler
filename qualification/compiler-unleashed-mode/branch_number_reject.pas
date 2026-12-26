{ Values without a common type. A number is never combined with a value of
  another kind; Int64, UInt64 and Comp in front of Currency lose values. }
program branch_number_reject;

{$mode unleashed}

type
  TE = (e0, e1);

var
  B: Boolean; N: Integer; I64: Int64; U64: UInt64; Cmp: Comp; Cur: Currency; Dbl: Double;
  S: string; A: AnsiString; C: Char; E: TE; O: TObject;

begin
  var R1 := if B then I64 else Cur;
  var R2 := if B then U64 else Cur;
  var R3 := if B then Cmp else Cur;
  var R4 := if B then 922337203685478 else Cur;
  Cur := case N of 1: 0; 2: I64; 3: Cur else 7;
  S := if B then 0 else 'a';
  var K1 := if B then 0 else 'a';
  var K2 := if B then 'a' else 0;
  var K3 := if B then N else S;
  var K4 := if B then S else N;
  var K5 := if B then Cur else S;
  var K6 := if B then A else Cur;
  var K7 := if B then Dbl else 'text';
  var K8 := if B then C else N;
  var K9 := if B then 0 else C;
  var L1 := if B then 0 else True;
  var L2 := if B then B else Cur;
  var L3 := if B then N else E;
  var L4 := if B then E else Cur;
  var L5 := if B then 0 else O;
  var L6 := if B then O else Dbl;
  var L7 := if B then 0 else nil;
  Cur := case N of 1: 0; 2: Cur else I64;
  Cur := if B then 0 else if N = 1 then Cur else Dbl;
end.
