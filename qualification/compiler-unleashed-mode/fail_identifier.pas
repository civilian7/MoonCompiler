program fail_identifier;

{ Fail is an ordinary name in Delphi; FPC makes it a keyword inside every
  constructor (the TP object "fail"), so a constructor calling a method
  Fail did not parse. Unleashed takes Delphi code: no "fail" keyword. }
{$mode unleashed}

type
  TParser = class
    Errors: Integer;
    procedure Fail(const Msg: string);
    constructor Create(Bad: Boolean);
  end;

procedure TParser.Fail(const Msg: string);
begin
  Inc(Errors);
  Write(Msg, ' ');
end;

constructor TParser.Create(Bad: Boolean);
begin
  if Bad then
    Fail('bad');
end;

begin
  var P := TParser.Create(True);
  WriteLn(P.Errors);
  P.Free;
end.