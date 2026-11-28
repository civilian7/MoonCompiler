program anon_inferred_call;

{ An inline variable inferred from an anonymous function is a function
  reference (Delphi): it is called with () and captures the locals it uses.
  (Calling without () - Delphi invokes it where a value is expected - is a
  separate gap, see docs\compiler-backlog.md.) }
{$mode unleashed}

procedure Run;
begin
  var Found := 3;
  var StillThere :=
    function: Boolean
    begin
      Result := Found > 2;
    end;
  var Twice :=
    function(AValue: Integer): Integer
    begin
      Result := AValue * 2;
    end;
  Found := 5;
  WriteLn(StillThere(), ' ', Twice(21));
end;

begin
  Run;
end.
