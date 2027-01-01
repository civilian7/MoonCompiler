{ %FAIL }
program short_properties_fail_init_class_var_26;

{$mode unleashed}

// only the fields of an instance
type
  TFoo = class
    class var FCount: Integer := 1;
  end;

begin
end.
