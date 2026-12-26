program type_attrs_incomplete;

{ a forward declaration with an attribute that is never completed }

uses
  SysUtils;

type
  MarkAttribute = class(TCustomAttribute)
  end;
  [Mark] TNever = class;
  [Mark] INever = interface;
  TUse = class
    Field: TNever;
  end;

begin
end.
