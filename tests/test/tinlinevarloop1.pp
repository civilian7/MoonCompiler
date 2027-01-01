{$mode unleashed}{$modeswitch classicprocvars}
program tinlinevarloop1; uses sysutils;
type
  TFn = reference to function: Integer; TPr = reference to procedure; TS = reference to function: string;
  TPv = function: Integer; TMt = function: Integer of object;
  TO1 = class N: Integer; constructor Create(A: Integer); function Get: Integer; procedure Run; end;
  TPair = (A: Integer; B: string);
var L: TArray<TFn>; Q: TArray<TS>; Bad: Integer;
procedure Chk(const Name, Got, Want: string); begin if Got <> Want then begin Inc(Bad); writeln('FAIL ', Name, ': ', Got, ' want ', Want); end; end;
function All: string; begin Result := ''; for var I := 0 to High(L) do Result := Result + IntToStr(L[I]()) + ' '; L := nil; end;
function AllS: string; begin Result := ''; for var I := 0 to High(Q) do Result := Result + Q[I]() + ' '; Q := nil; end;
procedure Add(const F: TFn); begin L := L + [F]; end;
procedure AddS(const F: TS); begin Q := Q + [F]; end;
constructor TO1.Create(A: Integer); begin N := A; end;
function TO1.Get: Integer; begin Result := N; end;
function F1: Integer; begin Result := 1; end;
function F2: Integer; begin Result := 2; end;
procedure TO1.Run;
begin
  for var I := 1 to 2 do begin var K := I; Add(() => N * 100 + K); Inc(N); end;
  Chk('self', All, '701 702 '.Replace('7', IntToStr(N)));
end;
procedure Nested(P: Integer);
begin
  var Sum := 0;
  for var I := 1 to 2 do
  begin
    var A := I * 10;
    for var J := 1 to 2 do
    begin
      var B := J;
      Add(() => P * 1000 + A + B + J + I * 100);
      Add(function: Integer begin Inc(A); Inc(Sum); Result := A; end);
      Inc(B, 5);
    end;
    Add(() => A);
  end;
  Chk('nested', All, '5117 11 5120 12 12 5227 21 5230 22 22 ');
  Chk('sum', IntToStr(Sum), '4');
end;
procedure Deep;
begin
  for var I := 1 to 3 do
  begin
    var S := 'x' + IntToStr(I);
    var Mk: TS := function: string
      begin
        var R: TArray<TS>;
        for var J := 1 to 2 do begin var T := S + IntToStr(J); R := R + [TS(function: string begin Result := T + S; end)]; end;
        S := S + '!';
        Result := R[0]() + R[1]();
      end;
    AddS(Mk);
  end;
  Chk('deep', AllS, 'x11x1!x12x1! x21x2!x22x2! x31x3!x32x3! ');
end;
procedure Mix;
  function Twice(F: TFn): Integer; begin Result := F() * 2; end;
begin
  var N := 0;
  while N < 3 do begin var C := N * N; Inc(N); if C = 1 then Continue; Add(() => C); end;
  Chk('while', All, '0 4 ');
  repeat var D := N; Dec(N); Add(() => D); if D = 2 then Break; until D = 0;
  Chk('repeat', All, '3 2 ');
  repeat var D := 'again'; AddS(() => D); until D <> '';
  Chk('repeat2', AllS, 'again ');
  for var X in [3, 1, 2] do Add(() => X); Chk('forin', All, '3 1 2 ');
  for var C in 'abc' do AddS(() => C + '.'); Chk('forin str', AllS, 'a. b. c. ');
  for var X := 3 downto 1 do Add(() => X); Chk('downto', All, '3 2 1 ');
  for var X := 1 to 3 do Chk('at once', IntToStr(Twice(() => X)), IntToStr(X * 2));
  var PA: array of TPair := [(1, 'one'), (2, 'two')];
  for var (A, B) in PA do begin AddS(() => IntToStr(A) + B); A := A + 5; end;
  Chk('tuple', AllS, '6one 7two ');
  var V: Integer;
  for V := 1 to 2 do Add(() => V);
  Chk('plain var', IntToStr(Length(L)), '2'); L := nil;
  for var I := 1 to 2 do begin var F: TPv := F1; if I = 2 then F := F2; Add(F); end; Chk('procvar', All, '1 2 ');
  for var I := 1 to 2 do begin var M: TMt := TO1.Create(I).Get; Add(M); end; Chk('method', All, '1 2 ');
  for var I := 1 to 2 do begin var O := TO1.Create(I); Add(O.Get); end; Chk('method2', All, '1 2 ');
  for var I := 1 to 2 do try var Z := I; Add(() => Z); finally var W := I + 7; Add(() => W); end; Chk('finally', All, '1 8 2 9 ');
  for var I := 1 to 2 do try raise Exception.Create('e' + IntToStr(I)); except on E: Exception do begin var T := E.Message; AddS(() => T); end; end;
  Chk('except', AllS, 'e1 e2 ');
  for var I := 1 to 2 do with TO1.Create(I) do begin var H := N * 3; Add(() => H); for var J := 1 to 2 do Add(() => H + J); end;
  Chk('with', All, '3 4 5 6 7 8 ');
  for var I := 1 to 2 do begin var O: TObject := TO1.Create(I); if O is TO1 var T then Add(() => T.N); end; Chk('pattern', All, '1 2 ');
end;
function Rec(N: Integer): Integer;
begin
  Result := 0;
  for var I := 1 to N do begin var K := I + Rec(N - 1); var F: TFn := () => K; Inc(Result, F()); end;
end;
function Gen<T>(const A: TArray<T>; Conv: TS): string;
begin
  var R: TArray<TFn>;
  for var X in A do begin var Y := SizeOf(X); R := R + [TFn(function: Integer begin Result := Y + Length(Conv()); end)]; end;
  Result := IntToStr(R[0]() + R[1]());
end;
begin
  Nested(5); Deep; Mix; TO1.Create(5).Run;
  Chk('rec', IntToStr(Rec(3)), '21');
  Chk('gen', Gen<Int64>([1, 2], () => 'ab'), '20');
  if Bad > 0 then Halt(1);
end.
