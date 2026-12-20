{ %OPT=-O3 }
{ A virtual call on a self that is more than a variable (an array element, a field through a pointer,
  a class reference from an array) computes self once into a temp: the self parameter and the VMT
  read come from the same value. The results must be those of calling through a plain variable. }
program tvirtselftemp1;

{$mode objfpc}

type
  TBase = class
    Value: Integer;
    constructor Create(AValue: Integer); virtual;
    function Weight: Integer; virtual;
    procedure Replace(var ASlot: TBase); virtual;
  end;

  TDouble = class(TBase)
    constructor Create(AValue: Integer); override;
    function Weight: Integer; override;
  end;

  TBaseClass = class of TBase;

  PHolder = ^THolder;
  THolder = record
    Item: TBase;
  end;

var
  Created: Integer;
  Indexed: Integer;

constructor TBase.Create(AValue: Integer);
begin
  Value := AValue;
  Inc(Created);
end;

function TBase.Weight: Integer;
begin
  Result := Value;
end;

procedure TBase.Replace(var ASlot: TBase);
begin
  { the slot self came from changes during the call: self must stay the old object }
  ASlot := TDouble.Create(Value + 100);
  Value := Value + 1;
end;

constructor TDouble.Create(AValue: Integer);
begin
  inherited Create(AValue);
end;

function TDouble.Weight: Integer;
begin
  Result := 2 * Value;
end;

function NextIndex: Integer;
begin
  Result := Indexed mod 4;
  Inc(Indexed);
end;

var
  Items: array[0..3] of TBase;
  Kinds: array[0..1] of TBaseClass;
  Holder: THolder;
  Holders: array[0..1] of PHolder;
  Old: TBase;
  I, Sum: Integer;
begin
  Kinds[0] := TBase;
  Kinds[1] := TDouble;
  for I := 0 to 3 do
    Items[I] := Kinds[I and 1].Create(I + 1);
  if Created <> 4 then
    halt(1);
  if not (Items[1] is TDouble) or (Items[2] is TDouble) then
    halt(2);

  Sum := 0;
  for I := 0 to 3 do
    Sum := Sum + Items[I].Weight;
  { 1 + 4 + 3 + 8 }
  if Sum <> 16 then
    halt(3);

  Indexed := 0;
  Sum := 0;
  for I := 1 to 8 do
    Sum := Sum + Items[NextIndex].Weight;
  if (Indexed <> 8) or (Sum <> 32) then
    halt(4);

  Holder.Item := Items[3];
  Holders[0] := @Holder;
  Holders[1] := @Holder;
  if Holders[1]^.Item.Weight <> 8 then
    halt(5);

  Old := Items[0];
  Items[0].Replace(Items[0]);
  if (Old.Value <> 2) or (Items[0].Value <> 101) or not (Items[0] is TDouble) then
    halt(6);
  if Items[0].Weight <> 202 then
    halt(7);

  writeln('ok');
end.
