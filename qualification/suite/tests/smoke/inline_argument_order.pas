program inline_argument_order;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$IFDEF FPC}{$mode unleashed}{$ENDIF}
{ The arguments of a call are calculated from left to right, whether or not the
  call is inlined, and an argument that borrows its text or its elements never
  points to what a later argument has given back. }
uses SysUtils;
type
  TInts = array of Integer;
var
  Log: string;
  Text: string;
  Ints: TInts;
  Junk: array of Pointer;
  Failed: Boolean;
procedure Waste;
var P: Pointer; K: Integer;
begin
  for K := 1 to 30 do
  begin
    GetMem(P, K * 16); FillChar(P^, K * 16, $77);
    SetLength(Junk, Length(Junk) + 1); Junk[High(Junk)] := P;
  end;
  for K := 0 to High(Junk) do FreeMem(Junk[K]);
  Junk := nil;
end;
procedure Mark(N: Integer); begin Log := Log + IntToStr(N); end;
function I(N: Integer): Integer; begin Mark(N); Result := N; end;
function D(N: Integer): Double; begin Mark(N); Result := N; end;
function S(N: Integer): string; begin Mark(N); Result := 's' + IntToStr(N); end;
function A(N: Integer): TInts; begin Mark(N); SetLength(Result, 1); Result[0] := N; end;
function NewText: Integer; begin Text := StringOfChar('n', 20 + Length(Log)); Waste; Result := 1; end;
function NewInts: Integer; begin SetLength(Ints, 400); Ints[0] := 7; Waste; Result := 1; end;
procedure Check(const AName, AGot, AWanted: string);
begin
  if AGot <> AWanted then
  begin
    WriteLn(AName, ': "', AGot, '" instead of "', AWanted, '"');
    Failed := True;
  end;
end;
procedure Values(P1: Integer; P2: Double; P3: string; const P4: string; P5: TInts; P6: Double; P7: string; P8: Integer); inline;
begin
  P3 := P3 + '!'; P7 := P7 + '?';
  Check('values', P3 + P4 + P7 + IntToStr(P1 + Round(P2 + P6) + P5[0] + P8), 's3!s4s7?22');
end;
procedure Few(P1: Integer; P2: string; P3: Integer); inline;
begin P2 := P2 + '!'; Check('few', P2 + IntToStr(P1 + P3), 's2!4'); end;
procedure Plain(P1: Integer; P2: string; const P3: string; P4: Double); 
begin P2 := P2 + '!'; Check('plain', P2 + P3 + IntToStr(P1 + Round(P4)), 's2!s35'); end;
procedure ConstText(const P1: string; P2: Integer); inline; begin Check('const text', IntToStr(Length(P1)) + P1[1], '20n'); end;
procedure ConstTextPlain(const P1: string; P2: Integer); begin Check('const text plain', IntToStr(Length(P1)) + P1[1], '20n'); end;
procedure ConstInts(const P1: TInts; P2: Integer); inline; begin Check('const ints', IntToStr(Length(P1)) + ' ' + IntToStr(P1[0]), '400 7'); end;
{ Delphi: the length before the call and the elements after it, '1 7' }
procedure OpenInts(const P1: array of Integer; P2: Integer); begin Check('open ints', IntToStr(Length(P1)) + ' ' + IntToStr(P1[0]), '400 7'); end;
procedure VarInt(var P1: Integer; P2: Integer); begin Check('var element', IntToStr(P1), '7'); Inc(P1, P2); end;
{ A record or array too large for a register is copied by the routine that is called: with what a later argument
  changed in it, as dcc64 37.0 does when the call is not inlined. The element is chosen in its turn; there dcc64
  reads the global variable At after the call, as it does with every global variable. }
type
  TLarge = record A, B, C, D: Integer; Items: array[0..3] of Integer; end;
  TNamed = record A: Integer; Name: string; end;
var
  Large: array[0..1] of TLarge;
  Named: array[0..1] of TNamed;
  At: Integer;
function NewLarge: Integer;
begin
  Large[0].A := 9; Large[0].Items[1] := 8; Named[0].A := 7; Named[0].Name := 'new'; At := 1;
  Result := 1;
end;
function LargeText(R: TLarge; N: Integer): string; inline; begin R.B := N; Result := IntToStr(R.A) + IntToStr(R.B); end;
function LargeTextPlain(R: TLarge; N: Integer): string; noinline; begin R.B := N; Result := IntToStr(R.A) + IntToStr(R.B); end;
function NamedText(R: TNamed; N: Integer): string; inline; begin Inc(R.A, N); Result := R.Name + IntToStr(R.A); end;
function NamedTextPlain(R: TNamed; N: Integer): string; noinline; begin Inc(R.A, N); Result := R.Name + IntToStr(R.A); end;
procedure ResetLarge;
begin
  FillChar(Large, SizeOf(Large), 0); Large[0].A := 1; Large[1].A := 5;
  Named[0].A := 1; Named[0].Name := 'old'; Named[1].A := 5; Named[1].Name := 'other'; At := 0;
end;
procedure RunLarge;
begin
  ResetLarge; Check('large', LargeText(Large[0], NewLarge), '91');
  ResetLarge; Check('large plain', LargeTextPlain(Large[0], NewLarge), '91');
  ResetLarge; Check('large element', LargeText(Large[At], NewLarge), '91');
  ResetLarge; Check('large element plain', LargeTextPlain(Large[At], NewLarge), '91');
  ResetLarge; Check('named', NamedText(Named[0], NewLarge), 'new8');
  ResetLarge; Check('named plain', NamedTextPlain(Named[0], NewLarge), 'new8');
  ResetLarge; Check('named element', NamedText(Named[At], NewLarge), 'new8');
  ResetLarge; Check('named element plain', NamedTextPlain(Named[At], NewLarge), 'new8');
end;
procedure Run;
begin
  RunLarge;
  Log := ''; Values(I(1), D(2), S(3), S(4), A(5), D(6), S(7), I(8)); Check('values order', Log, '12345678');
  Log := ''; Few(I(1), S(2), I(3)); Check('few order', Log, '123');
  Log := ''; Plain(I(1), S(2), S(3), D(4)); Check('plain order', Log, '1234');
  Log := '';
  Text := StringOfChar('o', 3); ConstText(Text, NewText);
  Text := StringOfChar('o', 3); ConstTextPlain(Text, NewText);
  Ints := nil; SetLength(Ints, 1); ConstInts(Ints, NewInts);
  Ints := nil; SetLength(Ints, 1); OpenInts(Ints, NewInts);
  Ints := nil; SetLength(Ints, 1); VarInt(Ints[0], NewInts); Check('var element written', IntToStr(Ints[0]), '8');
end;
begin
  Run;
  if not Failed then
    WriteLn('INLINE_ARGUMENT_ORDER_OK');
end.
