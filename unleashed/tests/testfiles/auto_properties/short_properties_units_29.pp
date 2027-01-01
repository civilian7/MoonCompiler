program short_properties_units_29;

{$mode unleashed}

// the fields' values of a generic and of a class of another unit
uses
  ushort_properties_29;

type
  TMore = class(TPlain)
  private
    FMore: Integer := 1;
  public
    property More;
  end;

  TIntBox = class(TBox<Integer>)
  private
    FOwn: Int64 := Int64(1) shl 40;
  public
    property Own;
  end;

function Sizes: Integer;
begin
  // specialized in a body
  var B := TBox<Double>.Create;
  Result := B.Size;
  B.Free;
end;

var
  M: TMore;
  I: TIntBox;
begin
  M := TMore.Create;
  if (M.Age <> 8) or (M.More <> 1) then Halt(1);
  M.Free;
  I := TIntBox.Create;
  I.Item := 3;
  if (I.Size <> 4) or (I.Extra <> 'more') or (I.Own <> Int64(1) shl 40) or (I.Item <> 3) then Halt(2);
  I.Free;
  if Sizes <> 4 then Halt(3);
end.
