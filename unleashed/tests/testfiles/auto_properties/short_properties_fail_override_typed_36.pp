{ %FAIL }
program short_properties_fail_override_typed_36;

{$mode unleashed}

type
  TBase = class
    property Text: Integer;
  end;

  TFoo = class(TBase)
    property Text: Integer; override;
  end;

begin
end.
