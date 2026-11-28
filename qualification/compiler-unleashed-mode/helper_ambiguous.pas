program helper_ambiguous;

{ Two unrelated helpers of one type both provide a property of the same
  name: the last one wins, with a warning naming both. }
{$mode unleashed}

type
  TBox = class
  end;

  TFirst = class helper for TBox
    function GetTag: string;
    property Tag: string read GetTag;
  end;

  TSecond = class helper for TBox
    function GetTag2: string;
    property Tag: string read GetTag2;
  end;

function TFirst.GetTag: string;
begin
  Result := 'first';
end;

function TSecond.GetTag2: string;
begin
  Result := 'second';
end;

begin
  var Box := TBox.Create;
  WriteLn(Box.Tag);
  Box.Free;
end.
