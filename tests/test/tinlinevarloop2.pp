{ %OPT=-O3 }
{$mode unleashed}{$modeswitch classicprocvars}
program tinlinevarloop2;
var Log, Tmp: string;
type TFn = reference to function: Integer;
var G: array[1..4] of TFn; N: Integer;
procedure Add(const F: TFn); begin Inc(N); G[N] := F; end;
procedure Show; begin for var I := 1 to N do begin WriteStr(Tmp, G[I]()); Log := Log + Tmp; WriteStr(Tmp, ' '); Log := Log + Tmp; end; Log := Log + '|'; N := 0; end;
procedure A;
begin
  for var I := 1 to 2 do try var Z := I; Add(function: Integer begin Result := Z; end); finally var W := I + 7; Add(function: Integer begin Result := W; end); end; Show;
end;
procedure B;
begin
  for var I := 1 to 2 do try Add(nil); N:=0; finally var W := I + 7; Add(function: Integer begin Result := W; end); end; Show;
end;
procedure C(I: Integer); 
begin
  while I < 3 do begin Inc(I); try var Z := 5; Add(function: Integer begin Result := Z; end); finally var W := 7; Add(function: Integer begin Result := W; end); end; end; Show;
end;
begin A; B; C(1);   if Log <> '1 8 2 9 |9 |5 7 5 7 |' then
    begin writeln(Log); Halt(1); end;
end.
