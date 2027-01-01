{$mode unleashed}{$modeswitch classicprocvars}
program tlambda1;
uses sysutils;
type
  TFunc = reference to function(X: Integer): Integer;
  TPred = reference to function(const S: string): Boolean;
  TAct = reference to procedure;
  TCmp = function(A, B: Integer): Integer;
  TNot = procedure(Sender: TObject) of object;
  TMy = class
    FCount: Integer;
    FOn: TNot;
    procedure Hook;
    property OnDo: TNot read FOn write FOn;
  end;
  TFuncOf<T, R> = reference to function(const X: T): R;
  TProcOf<T> = reference to procedure(const X: T);
  TList<T> = class
    Items: array of T;
    function Where(F: TFuncOf<T, Boolean>): TList<T>;
    procedure Each(P: TProcOf<T>);
  end;
function TList<T>.Where(F: TFuncOf<T, Boolean>): TList<T>;
begin
  Result := TList<T>.Create;
  for var I := 0 to High(Items) do
    if F(Items[I]) then
      Result.Items := Result.Items + [Items[I]];
end;
procedure TList<T>.Each(P: TProcOf<T>);
begin
  for var I := 0 to High(Items) do P(Items[I]);
end;
procedure TMy.Hook;
begin
  OnDo := Sender => Inc(FCount);
  OnDo(nil);
  OnDo := _ => begin Inc(FCount, 5); end;
  OnDo(Self);
end;
procedure Check(B: Boolean; N: Integer);
begin
  if not B then begin writeln('fail ', N); Halt(1); end;
end;
function Apply(F: TFunc; X: Integer): Integer;
begin
  Result := F(X);
end;
procedure Main;
var
  F: TFunc; P: TPred; A: TAct; C: TCmp; N, Sum: Integer;
begin
  N := 10;
  F := X => X * 2 + N;
  Check(F(3) = 16, 1);
  P := S => S.Length > 3;
  Check(P('abcd') and not P('a'), 2);
  A := () => N := 20;
  A();
  Check(N = 20, 3);
  A := () => Inc(N);
  A();
  Check(N = 21, 4);
  C := (A, B) => A - B;
  Check(C(5, 3) = 2, 5);
  Check(Apply(X => X + 1, 4) = 5, 6);
  Check(Apply(X => if X > 3 then 100 else 200, 4) = 100, 7);
  Check(Apply(X => begin Result := X; Inc(Result); end, 4) = 5, 8);
  Check(Apply(X => case X of 1: 10; 4: 40; else 0, 4) = 40, 9);
  F := X => Apply(Y => Y * X, 7);
  Check(F(6) = 42, 10);
  var L := TList<Integer>.Create;
  L.Items := [1, 2, 3, 4, 5];
  Sum := 0;
  L.Where(X => X mod 2 = 1).Each(X => Sum := Sum + X);
  Check(Sum = 9, 11);
  var M := TMy.Create;
  M.Hook;
  Check(M.FCount = 6, 12);
  P := S => $'<{S}>' = '<a>';
  Check(P('a'), 13);
end;
begin
  Main;
  writeln('ok');
end.
