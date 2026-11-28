program compare_options;

{ Delphi's TCompareOption set on Windows: coDigitAsNumbers sorts "a2" before
  "a10" (natural order), coIgnoreCase ignores case, no options compares
  plainly ("a10" before "a2"). }
{$mode unleashed}

uses
  SysUtils;

function Sign(AValue: Integer): Integer;
begin
  Result := if AValue < 0 then -1 else if AValue > 0 then 1 else 0;
end;

begin
  WriteLn(Sign(string.Compare('a2', 'a10', [coDigitAsNumbers])), ' ',
    Sign(string.Compare('a2', 'a10', [])), ' ',
    Sign(string.Compare('ABC', 'abc', [coIgnoreCase])));
end.
