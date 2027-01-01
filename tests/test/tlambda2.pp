{$mode unleashed}{$modeswitch classicprocvars}
program tlambda2; uses sysutils;
var Log, Tmp: string;
type
  TFn<T, R> = reference to function(const X: T): R;
  TFn2<A, B, R> = reference to function(const X: A; const Y: B): R;
  TPr<T> = reference to procedure(const X: T);
  TP = class Name: string; Age: Integer; constructor Create(const N: string; A: Integer); end;
  TSeq<T> = record
    Items: TArray<T>;
    function Map<R>(F: TFn<T, R>): TSeq<R>;
    function Where(F: TFn<T, Boolean>): TSeq<T>;
    function Fold<R>(Init: R; F: TFn2<R, T, R>): R;
    procedure Each(P: TPr<T>);
  end;
constructor TP.Create(const N: string; A: Integer); begin Name := N; Age := A; end;
function TSeq<T>.Map<R>(F: TFn<T, R>): TSeq<R>;
begin for var I := 0 to High(Items) do Result.Items := Result.Items + [F(Items[I])]; end;
function TSeq<T>.Where(F: TFn<T, Boolean>): TSeq<T>;
begin for var I := 0 to High(Items) do if F(Items[I]) then Result.Items := Result.Items + [Items[I]]; end;
function TSeq<T>.Fold<R>(Init: R; F: TFn2<R, T, R>): R;
begin Result := Init; for var I := 0 to High(Items) do Result := F(Result, Items[I]); end;
procedure TSeq<T>.Each(P: TPr<T>);
begin for var I := 0 to High(Items) do P(Items[I]); end;
function Conv<T, R>(const V: T; F: TFn<T, R>): R; begin Result := F(V); end;
function Ov(F: TFn<Integer, Integer>): string; overload; begin Result := 'int' + IntToStr(F(3)); end;
function Ov(F: TFn<Integer, string>): string; overload; begin Result := 'str' + F(3); end;
function Ov(F: TPr<Integer>): string; overload; begin F(3); Result := 'proc'; end;
function Ov(F: TFn2<Integer, Integer, Boolean>): string; overload; begin Result := 'two' + BoolToStr(F(3, 4), True); end;
type TG<T> = class class function Go(const A: TArray<T>; F: TFn<T, string>): string; class function In2(const V: T): string; end;
class function TG<T>.Go(const A: TArray<T>; F: TFn<T, string>): string;
begin
  Result := '';
  var S: TSeq<T>; S.Items := A;
  var Acc := ''; S.Each(X => Acc := Acc + F(X)); Result := Acc + Conv(1, Y => 'z') + S.Map(Y => F(Y)).Items[0];
end;
class function TG<T>.In2(const V: T): string;
begin
  var F: TFn<T, string> := X => 'g' + IntToStr(SizeOf(X));
  Result := F(V) + Conv<T, string>(V, X => 'c');
end;
var S: TSeq<Integer>; N: Integer;
begin
  S.Items := [1, 2, 3, 4];
  var M := S.Map(X => X * 2); begin WriteStr(Tmp, SizeOf(M.Items[0])); Log := Log + Tmp; WriteStr(Tmp, ' '); Log := Log + Tmp; WriteStr(Tmp, M.Items[3]); Log := Log + Tmp; Log := Log + '|'; end;
  var T := S.Map(X => 'n' + X.ToString); begin WriteStr(Tmp, T.Items[2]); Log := Log + Tmp; Log := Log + '|'; end;
  var D := S.Map(X => X / 2); begin WriteStr(Tmp, D.Items[0]:0:2); Log := Log + Tmp; WriteStr(Tmp, SizeOf(D.Items[0])); Log := Log + Tmp; Log := Log + '|'; end;
  var P := S.Where(X => X > 1).Map(X => TP.Create('p' + X.ToString, X * 10)); begin WriteStr(Tmp, P.Items[0].Name); Log := Log + Tmp; WriteStr(Tmp, P.Items[2].Age); Log := Log + Tmp; Log := Log + '|'; end;
  begin WriteStr(Tmp, S.Fold(100, (A, B) => A + B)); Log := Log + Tmp; Log := Log + '|'; end;
  begin WriteStr(Tmp, S.Fold('', (A, B) => A + B.ToString)); Log := Log + Tmp; Log := Log + '|'; end;
  begin WriteStr(Tmp, Conv(5, X => X + 0.5):0:1); Log := Log + Tmp; Log := Log + '|'; end;
  begin WriteStr(Tmp, Ov(X => X + 1)); Log := Log + Tmp; WriteStr(Tmp, ' '); Log := Log + Tmp; WriteStr(Tmp, Ov(X => X.ToString)); Log := Log + Tmp; WriteStr(Tmp, ' '); Log := Log + Tmp; WriteStr(Tmp, Ov(X => N := X)); Log := Log + Tmp; WriteStr(Tmp, ' '); Log := Log + Tmp; WriteStr(Tmp, Ov(X => Inc(N))); Log := Log + Tmp; WriteStr(Tmp, ' '); Log := Log + Tmp; WriteStr(Tmp, Ov((A, B) => A < B)); Log := Log + Tmp; WriteStr(Tmp, ' '); Log := Log + Tmp; WriteStr(Tmp, N); Log := Log + Tmp; Log := Log + '|'; end;
  begin WriteStr(Tmp, TG<Int64>.In2(3)); Log := Log + Tmp; WriteStr(Tmp, TG<Int64>.Go([7, 8], X => X.ToString)); Log := Log + Tmp; Log := Log + '|'; end;
  begin WriteStr(Tmp, Conv(3, X => Conv(4, Y => X * 10 + Y))); Log := Log + Tmp; Log := Log + '|'; end;
  begin WriteStr(Tmp, S.Map(X => S.Map(Y => X * Y).Fold(0, (A, B) => A + B)).Fold(0, (A, B) => A + B)); Log := Log + Tmp; Log := Log + '|'; end;
  var Arr: TArray<TFn<Integer, Integer>> := [X => X + 1, X => X * 7]; begin WriteStr(Tmp, Arr[0](1)); Log := Log + Tmp; WriteStr(Tmp, Arr[1](2)); Log := Log + Tmp; Log := Log + '|'; end;
  var D1 := 1.5; begin WriteStr(Tmp, SizeOf(D1)); Log := Log + Tmp; Log := Log + '|'; end; var D2 := Single(1.5); begin WriteStr(Tmp, SizeOf(D2)); Log := Log + Tmp; Log := Log + '|'; end;
  if Log <> '4 8|n3|0.508|p240|110|1234|5.5|int4 str3 proc proc twoTrue 4|g8c78z7|34|100|214|8|4|' then
    begin writeln(Log); Halt(1); end;
end.
