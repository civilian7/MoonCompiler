{ %FAIL }
program short_properties_fail_readonly_27;

{$mode unleashed}

// readonly leaves the field to the class
type
  TFoo = class
  strict private
    FX: Integer := 1;
  public
    property X; readonly;
  end;

var
  F: TFoo;

begin
  F.X := 2;
end.
