program helper_delphi_diff;

{ Delphi has only the last helper active: an earlier helper's member that the
  class also has is found here but not in Delphi - warned about. }
{$mode unleashed}

type
  TBox = class
    function Name: string;
  end;

  TOld = class helper for TBox
    function Name: string;
  end;

  TNew = class helper for TBox
    function Other: string;
  end;

function TBox.Name: string;
begin
  Result := 'class';
end;

function TOld.Name: string;
begin
  Result := 'old-helper';
end;

function TNew.Other: string;
begin
  Result := 'other';
end;

begin
  var Box := TBox.Create;
  WriteLn(Box.Name);
  Box.Free;
end.
