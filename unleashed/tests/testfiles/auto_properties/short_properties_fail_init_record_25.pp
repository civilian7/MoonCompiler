{ %FAIL }
program short_properties_fail_init_record_25;

{$mode unleashed}

// a record is made without a moment for it
type
  TFoo = record
    X: Integer := 1;
  end;

begin
end.
