{ %FAIL }
program short_properties_fail_init_not_const_24;

{$mode unleashed}

// the initial value of a field is a constant
type
  TFoo = class
  private
    FItem: TObject := TObject.Create;
  end;

begin
end.
