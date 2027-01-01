{ "=" of records compares what fields that hold routines are set to and calls none }
{$mode unleashed}
program trecordeq1;
uses SysUtils, Classes;

type
  TFn = function: Integer;
  TPlain = record A: Integer; F: TFn; end;
  TClosure = record A: Integer; F: TFunc<Integer>; end;
  TEvent = record Name: string; OnChange: TNotifyEvent; end;
  TObj = class procedure Change(Sender: TObject); end;

var
  Calls: Integer;

procedure Check(Ok: Boolean; const What: string);
begin
  if not Ok then begin WriteLn('FAILED: ', What); Halt(1); end;
end;

function F1: Integer; begin Inc(Calls); Result := 7; end;
function F2: Integer; begin Inc(Calls); Result := 7; end;
procedure TObj.Change(Sender: TObject); begin Inc(Calls); end;

begin
  var X, Y: TPlain;
  X.A := 1; Y.A := 1; X.F := @F1; Y.F := @F2;
  Check(not (X = Y) and (X <> Y), 'other functions');
  Y.F := @F1;
  Check(X = Y, 'one function');
  Y.F := nil;
  Check(X <> Y, 'nil');
  X.F := nil;
  Check(X = Y, 'both nil');

  var P, Q: TClosure;
  P.A := 0; Q.A := 0;
  P.F := () => F1;
  Check(P <> Q, 'closure and nil');
  Q := P;
  Check(P = Q, 'one closure');

  var V, W: TEvent;
  Check(V = W, 'no events');
  var A := autofree TObj.Create;
  var B := autofree TObj.Create;
  V.OnChange := @A.Change; W.OnChange := @B.Change;
  Check(V <> W, 'the same method of other objects');
  W.OnChange := @A.Change;
  Check(V = W, 'one event');
  Check(Calls = 0, 'nothing is called');
end.
