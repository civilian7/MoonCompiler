{ %FAIL }
{ %OPT=-Sew -vw }
program short_properties_fail_default_differs_33;

{$mode unleashed}

// 5 would not be written and come back as 7
type
  TFoo = class
  private
    FAge: Integer := 7;
  public
    property Age: Integer read FAge write FAge default 5;
  end;

begin
end.
