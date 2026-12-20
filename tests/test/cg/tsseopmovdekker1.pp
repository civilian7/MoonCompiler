{ %OPT=-O3 }
program tsseopmovdekker1;

{ x86 peephole MovapXOpMovapX2Op: 'movapd reg,reg2; op x,reg2; movapd reg2,reg'
  becomes 'op x,reg'.  On -O3 the three need not be adjacent, and reg was not
  checked between them: 'movapd %xmm10,%xmm12; subsd %xmm7,%xmm10;
  subsd %xmm10,%xmm12; movapd %xmm12,%xmm10' (t-(t-b) of Dekker's split)
  became 'subsd %xmm7,%xmm10; subsd %xmm10,%xmm10': the high half 0, the
  product's low half wrong.  Found by comparing random double code at -O2
  and -O3. }

{$mode delphi}

procedure TwoProduct(a, b: Double; out hi, lo: Double); inline;
const
  Split = 134217729.0;
var
  t, ah, al, bh, bl: Double;
begin
  hi:=a*b;
  t:=Split*a;
  ah:=t-(t-a);
  al:=a-ah;
  t:=Split*b;
  bh:=t-(t-b);
  bl:=b-bh;
  lo:=((ah*bh-hi)+ah*bl+al*bh)+al*bl;
end;

function Run(p0, p1, p2, p3: Double; n: Integer): Double; noinline;
var v0, v1, v2, v3, v4, v5, v6, v7, v8, v9, v10: Double; i: Integer;
begin
  v0 := p0 * 1.0000 + 0.0000;
  v1 := p1 * 1.3700 + 0.1100;
  v2 := p2 * 1.7400 + 0.2200;
  v3 := p3 * 2.1100 + 0.3300;
  v4 := p0 * 2.4800 + 0.4400;
  v5 := p1 * 2.8500 + 0.5500;
  v6 := p2 * 3.2200 + 0.6600;
  v7 := p3 * 3.5900 + 0.7700;
  v8 := p0 * 3.9600 + 0.8800;
  v9 := p1 * 4.3300 + 0.9900;
  v10 := p2 * 4.7000 + 1.1000;
  Result := 0;
  for i := 1 to n do
  begin
  v5 := 134217729.0 * v5;
  TwoProduct(v5, v1, v4, v6);
  Result := Result + (v0 * 1.00000 + v1 * 1.01300 + v2 * 1.02600 + v3 * 1.03900 + v4 * 1.05200 + v5 * 1.06500 + v6 * 1.07800 + v7 * 1.09100 + v8 * 1.10400 + v9 * 1.11700 + v10 * 1.13000) * 1e-3;
  end;
end;

var r: Double;
begin
  r := Run(1.0045, 0.731, 2.25, -0.5, 3);
  { the bits -O2 gives (IEEE double arithmetic: the same at every level) }
  if PInt64(@r)^ <> 4938224927512752474 then
  begin
    Writeln('wrong: ', PInt64(@r)^);
    Halt(1);
  end;
  Writeln('ok');
end.
