{$mode unleashed}{$modeswitch classicprocvars}
program tlambda3; uses sysutils;
type TFn = reference to function(const X: Integer): Integer; TPr = reference to procedure(X: Integer);
  TR = record A, B: Integer; end;
var Log: string;
procedure Each(const A: array of Integer; P: TPr); begin for var I := 0 to High(A) do P(A[I]); end;
function App(F: TFn; N: Integer = 1): Integer; begin Result := F(N); end;
type TW = class FSum: Integer; procedure Go; function Calc(X: Integer): Integer; end;
function TW.Calc(X: Integer): Integer; begin Result := X * FSum; end;
procedure TW.Go; begin FSum := 2; Each([1, 2], X => FSum += X); Each([1], X => begin Self.FSum := Calc(X); end); Log := Log + IntToStr(App(X => Calc(X) + 1, 3)); end;
procedure Loop;
begin
  var Fs: TArray<TFn>;
  for var I := 1 to 3 do begin var K := I * 10; Fs := Fs + [X => K + X + I]; end;
  for var I := 0 to 2 do Log := Log + ' ' + IntToStr(Fs[I](1));
  for var F in Fs do Log := Log + ' ' + IntToStr(App(X => F(X) + 1));
end;
procedure Exc;
begin
  for var I := 1 to 3 do
    try raise Exception.Create(IntToStr(I));
    except on E: Exception when App(X => X + I) = 3 do Log := Log + ' hit' + E.Message; on E: Exception do begin var M := E.Message; Each([0], X => Log := Log + ' m' + M); end; end;
end;
begin
  var W := TW.Create; W.Go; W.Free; Loop; Exc;
  var R: TR := (A: 1; B: 2); R.A := App(X => X + R.B); Log := Log + ' ' + IntToStr(R.A);
  Log := Log + ' ' + IntToStr(App(X => match X of 1: 10; 2: 20; else 0) + App(X => case X of 1: 7; else 8));
  Log := Log + ' ' + IntToStr(App(F := X => X * 3, N := 5)) + ' ' + $'{App(X => X + 1)}';
  if Log <> '16 12 23 34 13 24 35 m1 hit2 m3 3 17 15 2' then begin writeln(Log); Halt(1); end;
end.
