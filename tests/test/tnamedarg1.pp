{$mode unleashed}{$modeswitch classicprocvars}
program tnamedarg1; uses sysutils;
type
  TPv = function(X: Integer; const S: string): string;
  TFr = reference to function(A, B: Integer): Integer;
  TBase = class
    function F(AValue: Integer; AFlag: Boolean = False): string; virtual;
    constructor Create(AName: string = 'none'; Size: Integer = 1; Visible: Boolean = True);
  end;
  TSub = class(TBase) function F(AValue: Integer; AFlag: Boolean = False): string; override; 
    constructor Create(Extra: Integer); end;
  TG<T> = class class function Mk(A: T; B: Integer = 7; C: string = 'c'): string; end;
var Bad: Integer; Log: string;
procedure Chk(const Got, Want: string); begin if Got <> Want then begin Inc(Bad); writeln('FAIL: ', Got, ' want ', Want); end; end;
function TBase.F(AValue: Integer; AFlag: Boolean): string; begin Result := 'base'; end;
constructor TBase.Create(AName: string; Size: Integer; Visible: Boolean); begin Log := AName + IntToStr(Size) + BoolToStr(Visible, True); end;
function TSub.F(AValue: Integer; AFlag: Boolean): string; begin Result := 'sub' + IntToStr(AValue) + BoolToStr(AFlag, True) + inherited F(AFlag := True, AValue := 2); end;
constructor TSub.Create(Extra: Integer); begin inherited Create(Size := Extra); end;
class function TG<T>.Mk(A: T; B: Integer; C: string): string; begin Result := IntToStr(SizeOf(A)) + IntToStr(B) + C; if C = 'rec' then Result := Result + Mk(C := 'x', A := A); end;
function Draw(const Title: string; Width: Integer = 10; Height: Integer = 20; const Tag: string = 't'): string;
begin Result := Title + IntToStr(Width) + ',' + IntToStr(Height) + Tag; end;
function O(X: Integer; Y: Integer = 1): string; overload; begin Result := 'int' + IntToStr(X) + IntToStr(Y); end;
function O(X: string; Z: Integer = 2): string; overload; begin Result := 'str' + X + IntToStr(Z); end;
function O(Y: string; X: Boolean): string; overload; begin Result := 'rev' + Y + IntToStr(Ord(X)); end;
function Pv(X: Integer; const S: string): string; begin Result := IntToStr(X) + S; end;
procedure Out2(out A: Integer; var B: string; N: Integer = 3); begin A := N; B := B + '!'; end;
function Lam(Seed: Integer; F: TFr): Integer; begin Result := F(B := Seed, A := 100); end;
function Arr(const A: array of Integer; K: Integer = 5): Integer; begin Result := K; for var I := 0 to High(A) do Inc(Result, A[I]); end;
function Gen<T>(A: T; N: Integer = 4): string; begin Result := IntToStr(SizeOf(T) * 10 + N); end;
begin
  Chk(Draw('a', Height := 5), 'a10,5t');
  Chk(Draw(Height := 5, Title := 'b'), 'b10,5t');
  Chk(Draw(Tag := 'z', Title := 'c', Width := 1), 'c1,20z');
  Chk(Draw('d', 2, Tag := Draw(Title := 'i', Height := 3)), 'd2,20i10,3t');
  Chk(O(X := 5), 'int51'); Chk(O(X := 'q'), 'strq2'); Chk(O(X := True, Y := 'w'), 'revw1'); Chk(O(Y := 6, X := 5), 'int56'); Chk(O(Z := 9, X := 'k'), 'strk9');
  var P: TPv := Pv; Chk(P(S := 's', X := 4), '4s');
  var N: Integer; var S := 'v'; Out2(N := 8, B := S, A := N); Chk(IntToStr(N) + S, '8v!');
  Out2(B := S, A := var M); Chk(IntToStr(M) + S, '3v!!');
  Chk(IntToStr(Lam(F := (A, B) => A - B, Seed := 1)), '99');
  Chk(IntToStr(Arr(K := 1, A := [1, 2, 3])), '7');
  Chk(Gen<Int64>(N := 1, A := 5), '81');
  Chk(TG<Byte>.Mk(C := 'rec', A := 1), '17rec17x');
  var B: TBase := TSub.Create(Extra := 9); Chk(Log, 'none9True');
  Chk(B.F(AFlag := True, AValue := 1), 'sub1Truebase'); B.Free;
  TBase.Create(Visible := False).Free; Chk(Log, 'none1False');
  if Bad > 0 then Halt(1);
end.
