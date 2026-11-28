program with_for_var;

{ Delphi code this mode takes: a for var loop as the body of a with
  statement, and for var over a literal of string constants (the elements
  are strings: string methods work on them). }
{$mode unleashed}

uses
  SysUtils;

type
  TInfo = record
    Count: Integer;
  end;

var
  Info: TInfo;

begin
  Info.Count := 0;
  with Info do
  for var LIndex := 1 to 3 do
    Inc(Count, LIndex);
  var Total := 0;
  for var LSpec in ['a|b', 'c|d|e', 'keywords|ReservedWord|ReservedWord|longer than the others'] do
    Inc(Total, Length(LSpec.Split(['|'])));
  WriteLn(Info.Count, ' ', Total);
end.
