program sse_copy_kept;
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}
{$IFDEF FPC}{$mode unleashed}{$ENDIF}
{ 'movapd xmm0,xmm6; copy of a record; movapd xmm6,xmm0; addsd c,xmm0': the
  second move went as xmm0 still held the value, but xmm0 counted as free, and
  the copy of the record was then made through it. }
uses SysUtils;
type
  TBig = record A, B, C: Int64; end;
var
  Counter: Integer;
  Big: TBig;
  Log, Seen: string;
function Next: Integer; begin Inc(Counter); Result := Counter; end;
{ calls itself, so it is never inlined and the value comes in xmm0 }
function Value(N: Integer): Double; begin if N > 2 then Result := Value(N - 1) else Result := N; end;
procedure Use(P0: Integer; P1: Double; P2: TBig); inline;
begin
  P1 := P1 + 1;
  Log := Log + ' ' + IntToStr(P0) + ',' + IntToStr(Round(P1 * 10));
end;
procedure Check(const AGot, AWanted: string);
begin
  if AGot <> AWanted then
    WriteLn(AGot)
  else
    WriteLn('SSE_COPY_KEPT_OK');
end;
procedure Run;
var Name: string;
begin
  Name := 'loc';
  Use(Next, Value(2), Big);
  Seen := Log;
  Check(Seen, ' 1,30');
end;
begin
  Big.A := 20;
  Run;
end.
