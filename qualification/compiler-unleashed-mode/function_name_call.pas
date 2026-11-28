program function_name_call;

{ Delphi: a function's name in an expression of its body is a call (here of
  the parameterless overload), not its result; Result is the result. }
{$mode unleashed}

type
  TCanvas = class
    function Open: Boolean; overload;
    function Open(X: Integer): Boolean; overload;
  end;

function TCanvas.Open: Boolean;
begin
  Result := True;
end;

function TCanvas.Open(X: Integer): Boolean;
begin
  Result := (X > 0) and Open;
end;

begin
  var Canvas := TCanvas.Create;
  WriteLn(Canvas.Open(1), ' ', Canvas.Open(0));
  Canvas.Free;
end.
