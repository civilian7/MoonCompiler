{ %FAIL }
program auto_properties_fail_field_collision_05;

{$mode unleashed}

// FX already exists and is of another type
type
  TFoo = class
    FX: String;
    property X: Integer;
  end;

begin
end.
