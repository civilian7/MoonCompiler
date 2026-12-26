program branch_procvar;
{ An if, case, match or try expression whose values are routines, methods,
  anonymous functions or nil. Compiled with classic procvars: a name without
  arguments is a value of the procedural type that is asked for. }
{$mode unleashed}
{$modeswitch classicprocvars}
{$modeswitch pointertoprocvar}
{$APPTYPE CONSOLE}

uses
  SysUtils;

type
  TPlain = function(A: Integer): Integer;
  TMethod1 = function(A: Integer): Integer of object;
  TRef = reference to function(A: Integer): Integer;
  TNoArg = function: Integer;

  TBase = class
    Add: Integer;
    FEvent: TMethod1;
    function M(A: Integer): Integer;
    function N(A: Integer): Integer;
    property Event: TMethod1 read FEvent write FEvent;
  end;

function One(A: Integer): Integer;
begin
  Result := A + 10;
end;

function Two(A: Integer): Integer; overload;
begin
  Result := A + 20;
end;

function Two(const A: string): Integer; overload;
begin
  Result := -1;
end;

function Seven: Integer;
begin
  Result := 7;
end;

function Eight: Integer;
begin
  Result := 8;
end;

function TBase.M(A: Integer): Integer;
begin
  Result := A + 100 + Add;
end;

function TBase.N(A: Integer): Integer;
begin
  Result := A + 200 + Add;
end;

function UsePlain(F: TPlain): Integer;
begin
  if Assigned(F) then
    Result := F(1)
  else
    Result := -1;
end;

function UseMethod(F: TMethod1): Integer;
begin
  if Assigned(F) then
    Result := F(1)
  else
    Result := -1;
end;

function UseRef(F: TRef): Integer;
begin
  if Assigned(F) then
    Result := F(1)
  else
    Result := -1;
end;

function Pick(C: Boolean): TPlain;
begin
  Result := if C then One else Two;
end;

procedure Run(C: Boolean; O: TBase);
var
  P: TPlain;
  M: TMethod1;
  R: TRef;
  Z: TNoArg;
begin
  var K: Integer := if C then 1 else 0;
  { routines: names, addresses, nil on either side }
  P := if C then One else Two;
  Write(P(1), ' ', UsePlain(if C then One else Two), ' ', UsePlain(Pick(C)));
  P := if C then @One else @Two;
  Write(' ', P(1));
  P := if C then nil else Two;
  Write(' ', UsePlain(P));
  P := if C then One else nil;
  Write(' ', UsePlain(P));
  P := case K of 0: nil; 1: Two; else One;
  Write(' ', UsePlain(P));
  P := match K of 0: One; else Two;
  Write(' ', UsePlain(P));
  P := try One except nil;
  WriteLn(' ', UsePlain(P));

  { methods }
  M := if C then O.M else O.N;
  Write(M(1), ' ', UseMethod(if C then O.M else O.N));
  M := if C then nil else O.N;
  Write(' ', UseMethod(M));
  O.Event := if C then O.N else nil;
  Write(' ', UseMethod(O.Event));
  M := case K of 0: O.M; else O.Event;
  Write(' ', UseMethod(M));
  M := match C: O.M; else O.N;
  Write(' ', UseMethod(M));
  M := try O.M except O.N;
  WriteLn(' ', UseMethod(M));

  { function references: routines, methods, anonymous functions with captures }
  R := if C then One else O.N;
  Write(R(1));
  R := if C then
    function(A: Integer): Integer
    begin
      Result := A + K * 1000;
    end
  else
    function(A: Integer): Integer
    begin
      P := One;
      Result := P(A) - 5000;
    end;
  Write(' ', R(1));
  R := if C then nil else function(A: Integer): Integer begin Result := A * 9 end;
  Write(' ', UseRef(R));
  var Declared: TRef := if C then function(A: Integer): Integer begin Result := A * 8 end else Two;
  Write(' ', Declared(1));
  R := match K of 0: Declared; else nil;
  WriteLn(' ', UseRef(R));

  { the condition calls the function, the values are its address }
  Z := if (Seven = 7) and C then Seven else Eight;
  Write(Z());
  Z := case Seven of 7: Eight; else Seven;
  Write(' ', Z());
  { without a procedural type both are calls }
  K := if C then Seven else Eight;
  WriteLn(' ', K);
end;

begin
  var O := TBase.Create;
  O.Add := 1;
  Run(True, O);
  Run(False, O);
  O.Free;
end.
