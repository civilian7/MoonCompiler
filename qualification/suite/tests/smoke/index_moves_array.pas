program index_moves_array;
{$APPTYPE CONSOLE}
{$IFDEF FPC}{$mode unleashed}{$ENDIF}
{ A call in an index, or beside an element, that gives the array another
  storage: the element is that of the new array, for reading and writing.
  The expected values are those of Delphi 13 as well. }
uses SysUtils;
type
  TRec = record A, B: Integer; S: string; end;
  TBig = record A, B, C, D: Int64; end;
  TSet = set of Byte;
  TPk = packed record X: Byte; Y: Integer; end;
  THold = class Items: array of Integer; Kids: array of THold; Recs: array of TRec; end;
var
  I4: array of Integer; Fl: array of Boolean; St: array of string; Re: array of TRec; Bg: array of TBig;
  Db: array of Double; Sg: array of Single; Se: array of TSet; Pk: array of TPk; I8: array of Int64; B1: array of Byte;
  Ar: array of array of Integer; Fx: array of array[0..3] of Integer; Vr: array of Variant; Ic: array of IInterface; Pr: array of TFunc<Integer>;
  Failed: Boolean; H: THold; Junk: array of Pointer; W: array of Word;
procedure Waste; var P: Pointer; K: Integer;
begin for K := 1 to 30 do begin GetMem(P, K * 40); FillChar(P^, K * 40, $77); SetLength(Junk, Length(Junk) + 1); Junk[High(Junk)] := P; end;
  for K := 0 to High(Junk) do FreeMem(Junk[K]); Junk := nil; end;
function N: Integer; { grows everything by 500; returns 1 }
var L: Integer;
begin
  L := Length(I4) + 500;
  SetLength(I4, L); SetLength(Fl, L); SetLength(St, L); SetLength(Re, L); SetLength(Bg, L); SetLength(Db, L); SetLength(Sg, L); SetLength(Se, L);
  SetLength(Pk, L); SetLength(I8, L); SetLength(B1, L); SetLength(Ar, L); SetLength(Fx, L); SetLength(Vr, L); SetLength(W, L);
  SetLength(H.Items, L); SetLength(H.Kids, L); SetLength(H.Recs, L);
  Waste; Result := 1;
end;
function NS: string; begin Result := 's' + IntToStr(N); end;
function NB: Boolean; begin Result := N = 1; end;
function ND: Double; begin Result := N + 0.5; end;
function NR: TRec; begin Result.A := N; Result.B := 7; Result.S := 'r'; end;
function NBig: TBig; begin Result.A := N; Result.D := 9; end;
function NArr: TArray<Integer>; begin SetLength(Result, 2); Result[1] := N + 60; end;
procedure Init; var K: Integer;
begin
  I4 := nil; Fl := nil; St := nil; Re := nil; Bg := nil; Db := nil; Sg := nil; Se := nil; Pk := nil; I8 := nil; B1 := nil; Ar := nil; Fx := nil; Vr := nil; W := nil; 
  H := THold.Create; N;
  for K := 0 to 9 do begin I4[K] := 10 + K; St[K] := 'e' + IntToStr(K); Re[K].A := 20 + K; Re[K].S := 'q' + IntToStr(K); Bg[K].A := 30 + K; Bg[K].D := 40 + K;
    Db[K] := K + 0.25; Sg[K] := K + 0.5; Se[K] := [K]; Pk[K].Y := 50 + K; I8[K] := 60 + K; B1[K] := K; SetLength(Ar[K], 4); Ar[K][1] := 70 + K; Fx[K][1] := 80 + K; Vr[K] := 90 + K; W[K] := 100 + K;
    H.Items[K] := 110 + K; H.Kids[K] := THold.Create; SetLength(H.Kids[K].Items, 3); H.Kids[K].Items[1] := 120 + K; H.Recs[K].S := 'h' + IntToStr(K); end;
end;
procedure T(const Name, Expected: string; P: TFunc<string>);
var S: string;
begin
  Init;
  try S := P(); except on E: Exception do S := E.ClassName; end;
  if S <> Expected then begin Writeln(Name, ': "', S, '" instead of "', Expected, '"'); Failed := True; end;
end;
var R: TRec; B: TBig; X: Integer; D: Double;
begin
  T('i4 rd', '11', function: string begin Result := IntToStr(I4[N]); end);
  T('fl wr', 'True', function: string begin Fl[0] := N > 0; Fl[N] := N > 0; Result := BoolToStr(Fl[0] and Fl[1], True); end);
  T('fl cond', 'True', function: string begin Fl[0] := NB and NB; Fl[2] := NB or NB; Fl[3] := not NB; Result := BoolToStr(Fl[0] and Fl[2] and not Fl[3], True); end);
  T('st wr', 's1s1xe2', function: string begin St[0] := NS; St[N] := NS + 'x'; Result := St[0] + St[1] + St[2]; end);
  T('st cat', 'e0s1e1e2', function: string begin St[0] := St[0] + NS; St[2] := St[N] + St[N + 1]; Result := St[0] + St[2]; end);
  T('re wr', '1r6s1', function: string begin Re[0] := NR; Re[N] := NR; Re[2].A := N + 5; Re[N + 2].S := NS; Result := IntToStr(Re[0].A) + Re[1].S + IntToStr(Re[2].A) + Re[3].S; end);
  T('re rd', '21q1q1', function: string begin R := Re[N]; Result := IntToStr(R.A) + R.S + Re[N].S; end);
  T('bg', '9 41 31', function: string begin Bg[0] := NBig; Bg[2] := Bg[N]; B := Bg[N + 1]; Result := IntToStr(Bg[0].D) + ' ' + IntToStr(Bg[2].D) + ' ' + IntToStr(B.A); end);
  T('db', '500 150', function: string begin Db[0] := ND; Db[N] := Db[1] + ND; D := Db[2] * N + Db[N]; Result := IntToStr(Round(D * 100)) + ' ' + IntToStr(Round(Db[0] * 100)); end);
  T('sg', '150 150', function: string begin Sg[0] := ND; Sg[N] := N; D := Sg[2] / N - Sg[N]; Result := IntToStr(Round(D * 100)) + ' ' + IntToStr(Round(Sg[0] * 100)); end);
  T('se', 'True', function: string begin Se[0] := [N]; Se[2] := Se[N] + [Byte(N + 6)]; Result := BoolToStr((1 in Se[0]) and (7 in Se[2]) and (N in Se[1]), True); end);
  T('pk', '1 52', function: string begin Pk[0].Y := N; Pk[N].Y := Pk[N].Y + N; Result := IntToStr(Pk[0].Y) + ' ' + IntToStr(Pk[1].Y); end);
  T('i8', '63 5 130 66', function: string begin I8[0] := N; I8[2] := I8[3] div N; I8[4] := I8[N] mod 7; I8[5] := I8[5] shl N; I8[6] := I8[6] * N; Result := IntToStr(I8[2]) + ' ' + IntToStr(I8[4]) + ' ' + IntToStr(I8[5]) + ' ' + IntToStr(I8[6]); end);
  T('b1', '2 5 102', function: string begin B1[0] := N; B1[3] := B1[3] - N; B1[4] := B1[4] xor N; W[N] := W[N] + N; Result := IntToStr(B1[3]) + ' ' + IntToStr(B1[4]) + ' ' + IntToStr(W[1]); end);
  T('ar', '1 72 61', function: string begin Ar[0][1] := N; Ar[N][N] := Ar[N][N] + N; Ar[2] := NArr; Result := IntToStr(Ar[0][1]) + ' ' + IntToStr(Ar[1][1]) + ' ' + IntToStr(Ar[2][1]); end);
  T('fx', '1 82', function: string begin Fx[0][1] := N; Fx[N][N] := Fx[N][N] + N; Result := IntToStr(Fx[0][1]) + ' ' + IntToStr(Fx[1][1]); end);
  T('vr', '1s193', function: string begin Vr[0] := N; Vr[N] := NS; Vr[2] := Vr[2] + N; Result := string(Vr[0]) + string(Vr[1]) + string(Vr[2]); end);
  T('inc', '12 10 2 63', function: string begin Inc(I4[N], N); Inc(I4[2]); Dec(I4[N + 2], 3); Inc(B1[N], N); Inc(I8[N], N + 1); Result := IntToStr(I4[1]) + ' ' + IntToStr(I4[3]) + ' ' + IntToStr(B1[1]) + ' ' + IntToStr(I8[1]); end);
  T('h', '112 6 h1s1', function: string begin H.Items[N] := H.Items[N] + N; H.Kids[N].Items[N] := N + 5; H.Recs[N].S := H.Recs[N].S + NS; Result := IntToStr(H.Items[1]) + ' ' + IntToStr(H.Kids[1].Items[1]) + ' ' + H.Recs[1].S; end);
  T('cmp', 'TrueTrueTrueFalseTrue', function: string begin Result := BoolToStr(I4[1] = N + 10, True) + BoolToStr(St[1] = Copy('e1', N, 2), True) + BoolToStr(Db[1] < ND, True) + BoolToStr(I4[N] > I4[N + 1], True) + BoolToStr(I8[1] = 60 + N, True); end);
  T('case', 'ok', function: string begin case I4[N] of 11: Result := 'ok' else Result := 'bad' end; if Fl[N] then Result := Result + '!'; end);
  T('for', '36', function: string var J: Integer; begin X := 0; for J := I4[N] to I4[N + 2] do Inc(X, J); Result := IntToStr(X); end);
  T('with', '21q1', function: string begin with Re[N] do Result := IntToStr(A) + S; end);
  T('addr', '112', function: string begin Result := IntToStr(PInteger(@I4[N])^) + IntToStr(Length(St[N])); end);
  T('arg', '11 e1 2113', function: string begin Result := Format('%d %s %d', [I4[N], St[N], Re[N].A]) + IntToStr(Integer(I4[2] + N)); end);
  { with the checks Inc is an addition: the address of the element is not
    calculated before the value }
  {$Q+}{$R+}
  T('inc checked', '12 10 2 63', function: string begin Inc(I4[N], N); Inc(I4[2]); Dec(I4[N + 2], 3); Inc(B1[N], N); Inc(I8[N], N + 1); Result := IntToStr(I4[1]) + ' ' + IntToStr(I4[3]) + ' ' + IntToStr(B1[1]) + ' ' + IntToStr(I8[1]); end);
  T('rd checked', '11e1 71', function: string begin Result := IntToStr(I4[N]) + St[N] + ' ' + IntToStr(Ar[N][N]); end);
  if not Failed then
    Writeln('INDEX_MOVES_ARRAY_OK');
end.
