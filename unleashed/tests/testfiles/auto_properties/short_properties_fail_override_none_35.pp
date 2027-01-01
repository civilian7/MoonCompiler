{ %FAIL }
program short_properties_fail_override_none_35;

{$mode unleashed}

// without "override" it would be the property of FText
type
  TFoo = class
  private
    FText: Integer;
  public
    property Text; override;
  end;

begin
end.
