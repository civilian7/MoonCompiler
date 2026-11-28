program helper_multi_default;

{ Several helpers of one type: the default array property of an earlier
  helper still works when a later helper has none (it was lost before). }
{$mode unleashed}

type
  TBox = class
  end;

  TBoxItems = class helper for TBox
    function Get(AIndex: Integer): string;
    property Items[AIndex: Integer]: string read Get; default;
  end;

  TBoxTwo = class helper for TBox
    function Two: string;
  end;

function TBoxItems.Get(AIndex: Integer): string;
begin
  Result := 'item' + Chr(Ord('0') + AIndex);
end;

function TBoxTwo.Two: string;
begin
  Result := 'two';
end;

begin
  var Box := TBox.Create;
  WriteLn(Box[3], ' ', Box.Two);
  Box.Free;
end.
