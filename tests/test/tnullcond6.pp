{$mode unleashed}
{$modeswitch classicprocvars}
{ the null operators and type patterns in inline and generic routines, closures and loops }
program tnullcond6;

uses
  SysUtils, uinlnull;

var
  Calls: Integer;

procedure Check(ACode: Integer; AOk: Boolean);
begin
  if not AOk then
  begin
    WriteLn('failed ', ACode);
    Halt(ACode);
  end;
end;

function Index: Integer;
begin
  Inc(Calls);
  Result := 1;
end;

procedure Elements;
var
  Items: array[0..2] of TNode;
  List: TArray<TNode>;
begin
  Items[1] := nil;
  Items[Index] ??= TNode.Create;
  Check(1, (Calls = 1) and (Items[1] <> nil));
  Items[1].Next ??= Items[1];
  Items[Index].Next ??= nil;
  Check(2, (Calls = 2) and (Items[1].Next = Items[1]));
  List := nil;
  List ??= [Items[1]];
  Check(3, Length(List) = 1);
  Check(4, List?[0]?.Next?.Name = '');
  Items[1].Free;
end;

procedure Closures(AObject: TObject);
var
  Get: reference to function: string;
  I: Integer;
begin
  Get := nil;
  Check(10, Get?.() ?? 'none' = 'none');
  if AObject is TNode var Node then
    Get := function: string begin Result := Node?.Name ?? '' end;
  Check(11, Get?.() ?? 'none' = 'one');
  if not (AObject is TNode var Same) then
    Halt(12)
  else
    Check(12, Same.Name = 'one');
  I := 0;
  repeat
    Inc(I);
  until (I > 5) or (AObject is TNode var Last) and (Last.Name = 'one');
  Check(13, I = 1);
  for I := 1 to 3 do
    if AObject is TNode var Node then
    begin
      if I = 2 then
        Continue;
      Inc(Calls, Node.Name.Length);
    end;
  case AObject is TNode var Node of
    True: Check(14, Node.Name = 'one');
    False: Halt(14);
  end;
  with TNode(AObject) do
    if Next is TNode var Node then
      Check(15, Node.Name = 'two');
  try
    Check(16, AObject is TNode var Node and (Node.Name = 'one'));
  finally
    Inc(Calls);
  end;
end;

var
  One, Two: TNode;
  Bag: TBag<TNode>;
  Any: TBag<TObject>;
begin
  Elements;
  One := TNode.Create;
  One.Name := 'one';
  Two := TNode.Create;
  Two.Name := 'two';
  One.Next := Two;
  Check(20, NextName(One) + NextName(Two) + NextName(nil) = 'two--');
  Check(21, AsNode(One) + AsNode(nil) = 'one?');
  Closures(One);
  Bag := TBag<TNode>.Create;
  Check(22, Bag.Kind = 'nil');
  Bag.Item := Two;
  Check(23, Bag.Kind = 'two');
  Any := TBag<TObject>.Create;
  Any.Item := Bag;
  Check(24, Any.Kind.StartsWith('TBag'));
  Check(25, Any.Other<TNode> = nil);
  Any.Item := One;
  Check(26, Any.Other<TNode> = One);
  Any.Free;
  Bag.Free;
  One.Free;
  Two.Free;
end.
