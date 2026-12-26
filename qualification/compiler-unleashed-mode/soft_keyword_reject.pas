program soft_keyword_reject;
{ Must not compile: the name and the keyword are both possible, or neither. }
{$mode unleashed}
type
  TThing = class
    procedure Done;
  end;

function Defer(O: TThing): TThing;
begin
  Result := O;
end;

function Autofree(O: TThing): TThing;
begin
  Result := O;
end;

procedure TThing.Done;
begin
end;

procedure Both;
var
  A, B: TThing;
begin
  A := TThing.Create;
  defer (A).Done;
  B := autofree (A);
end;

procedure Neither;
var
  X: Integer;
begin
  X := 1;
  match(X);
  lock(X);
  X := match(X);
end;

begin
  Both;
  Neither;
end.
