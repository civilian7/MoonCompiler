{$mode unleashed}{$modeswitch classicprocvars}
program tfuncrefprocvar1;
{ a procedure or method variable is passed as a function reference: it was
  called, or passed without a conversion }
type
  TFn = reference to function: Integer;
  TFo = reference to function(X: Integer): Integer;
  TPv = function: Integer;
  TPo = function(X: Integer): Integer;
  TMt = function: Integer of object;
  TO1 = class N: Integer; function Get: Integer; end;
var Sum: Integer;
function TO1.Get: Integer; begin Result := N; end;
function F1: Integer; begin Result := 1; end;
function F2(X: Integer): Integer; begin Result := X * 2; end;
procedure Add(const F: TFn); begin Sum := Sum * 10 + F(); end;
procedure AddV(F: TFn); begin Sum := Sum * 10 + F(); end;
procedure AddO(F: TFo); begin Sum := Sum * 10 + F(4); end;
procedure Go;
var V: TPv;
begin
  V := F1; Add(V); AddV(V);
  var W: TPv := F1; Add(W); AddV(W);
  var O := TO1.Create; O.N := 7;
  var M: TMt := O.Get; Add(M); AddV(M); Add(O.Get);
  var P: TPo := F2; AddO(P);
  O.Free;
end;
begin
  Go;
  if Sum <> 11117778 then Halt(1);
end.
