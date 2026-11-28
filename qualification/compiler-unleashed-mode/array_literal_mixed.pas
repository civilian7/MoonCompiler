program array_literal_mixed;

{ An array literal of an integer and a real: [1, 1.5] to an open array of
  Single, and [Int, Double] to an array of const (Format's '%.*f'). Unleashed
  widens all-integer literals to LongInt; that must not convert a real
  element to LongInt. }
{$mode unleashed}

uses
  SysUtils;

function Total(const AValues: array of Single): Single;
begin
  Result := 0;
  for var Value in AValues do
    Result := Result + Value;
end;

const
  Decimals = 2;

begin
  var Value: Double := 3.14159;
  WriteLn(Total([1, 1.5]):0:1, ' ', Format('%.*f', [Decimals, Value]), ' ', Length([0, 255, 0]));
end.
