{$mode unleashed}{$modeswitch classicprocvars}
program tinlinevarloop3;
{ variables of a while condition belong to the iteration; the scope of repeat }
type
  TFn = reference to function: Integer;
  TNode = class N: Integer; Next: TObject; end;
var L: TArray<TFn>; Left: Integer = 3;
function Read(out N: Integer): Boolean;
begin N := Left * 5; Dec(Left); Result := Left >= 0; end;
function All: Integer;
begin Result := 0; for var I := 0 to High(L) do Result := Result * 100 + L[I](); L := nil; end;
procedure Go;
begin
  var First := TNode.Create; First.N := 11; var Second := TNode.Create; Second.N := 22; First.Next := Second;
  var O: TObject := First;
  while O is TNode var V do begin L := L + [TFn(function: Integer begin Result := V.N; end)]; O := V.Next; end;
  if All <> 1122 then Halt(1);
  First.Free; Second.Free;
  while Read(var K) do L := L + [TFn(function: Integer begin Result := K; end)];
  if All <> 151005 then Halt(2);
  repeat var R := Left; Inc(Left); L := L + [TFn(function: Integer begin Result := R + 50; end)]; until R = 1;
  if All <> 495051 then Halt(3);
  repeat var R := 'x'; until R = 'x';
end;
begin Go; end.
