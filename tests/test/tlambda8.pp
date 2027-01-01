program tlambda8;

{ %OPT=-Sew }

{ () => ...: the parameters of the target are not used, however many it has }

{$mode unleashed}

uses
  SysUtils;

type
  TNotify = procedure(Sender: TObject) of object;
  TMany = procedure(Sender: TObject; var Value: string; const Name: string; out Done: Boolean) of object;
  TPlain = function(A: Integer; B: Double): Integer;
  TButton = class
    OnClick: TNotify;
    OnMany: TMany;
  end;

var
  Calls: Integer;

procedure Check(Ok: Boolean; Nr: Integer);
begin
  if not Ok then
  begin
    WriteLn('failed ', Nr);
    Halt(1);
  end;
end;

{ the one without parameters comes first, also with a value to drop }
function Over(P: TProc): string; overload;
begin
  Result := 'none';
end;

function Over(P: TProc<Integer>): string; overload;
begin
  Result := 'one';
end;

function Value(F: TFunc<Integer>): string; overload;
begin
  Result := 'none ' + F().ToString;
end;

function Value(F: TFunc<Integer, Integer>): string; overload;
begin
  Result := 'one ' + F(1).ToString;
end;

function Mixed(P: TProc): string; overload;
begin
  Result := 'proc';
end;

function Mixed(F: TFunc<Integer, Integer>): string; overload;
begin
  Result := 'func';
end;

{ none without: the value of the body decides }
function Kind(F: TFunc<Integer, Integer>): string; overload;
begin
  Result := 'i' + F(1).ToString;
end;

function Kind(F: TFunc<Integer, string>): string; overload;
begin
  Result := 's' + F(1);
end;

function Map<T, R>(const X: T; F: TFunc<T, R>): R;
begin
  Result := F(X);
end;

function Seven: Integer;
begin
  Inc(Calls);
  Result := 7;
end;

procedure Test;
begin
  var B := TButton.Create;
  B.OnClick := () => Inc(Calls);
  B.OnClick(B);
  Check(Calls = 1, 1);
  B.OnClick := () => begin Calls := 5; end;
  B.OnClick(nil);
  Check(Calls = 5, 2);
  B.OnMany := () => Inc(Calls);
  var S := 'kept';
  var Done := False;
  B.OnMany(B, S, 'x', Done);
  Check((Calls = 6) and (S = 'kept'), 3);
  var P: TPlain := () => 3;
  Check(P(1, 2.5) = 3, 4);
  var N := 4;
  var F: TFunc<Integer, Integer> := () => N * 2;
  N := 5;
  Check(F(1) = 10, 5);
  Check(Over(() => Inc(Calls)) = 'none', 6);
  Check(Value(() => 2) = 'none 2', 7);
  Check(Mixed(() => Seven) = 'proc', 8);
  Check((Kind(() => 4) = 'i4') and (Kind(() => 'ab') = 'sab'), 9);
  Check(Map<Integer, string>(1, () => 'm') = 'm', 10);
  Check(Map(1, () => 'n') = 'n', 11);
  B.Free;
end;

begin
  Test;
end.
