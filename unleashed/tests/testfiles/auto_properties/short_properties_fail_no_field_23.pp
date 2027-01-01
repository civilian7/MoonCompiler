{ %FAIL }
program short_properties_fail_no_field_23;

{$mode unleashed}

// nothing to take the type from
type
  TFoo = class
  public
    property Age;
  end;

begin
end.
