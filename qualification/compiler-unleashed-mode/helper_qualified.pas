program helper_qualified;

{ unleashed: X.(T).Member names whose member is meant. T a helper: that
  helper's member, though another helper is the one in scope. T a class X
  is: the class's member though a helper hides it (virtual calls still
  dispatch). }
{$mode unleashed}

type
  TBase = class
    function Name: string; virtual;
  end;

  TChild = class(TBase)
    function Name: string; override;
  end;

  THelperA = class helper for TBase
    function Name: string;
    function Tag: string;
  end;

  THelperB = class helper for TBase
    function Tag: string;
  end;

function TBase.Name: string;
begin
  Result := 'base';
end;

function TChild.Name: string;
begin
  Result := 'child';
end;

function THelperA.Name: string;
begin
  Result := 'helperA';
end;

function THelperA.Tag: string;
begin
  Result := 'tagA';
end;

function THelperB.Tag: string;
begin
  Result := 'tagB';
end;

begin
  var Item: TBase := TBase.Create;
  var Child: TBase := TChild.Create;
  WriteLn(Item.(TBase).Name, ' ', Item.(THelperA).Name, ' ', Item.(THelperA).Tag, ' ',
    Item.(THelperB).Tag, ' ', Child.(TBase).Name);
  Child.Free;
  Item.Free;
end.
