program generic_constructor_constraint_reject;
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

type
  THidden = class
  strict private
    constructor Create;
  end;
  THiddenKid = class(THidden)
  end;
  TMaker<T: class, constructor> = class
  end;
  TBoth<T: record, constructor> = class
  end;
  TMixed<T: record, class> = class
  end;
  TRecIntf<T: record, IInterface> = class
  end;

constructor THidden.Create;
begin
end;

var
  A: TMaker<THidden>;
  B: TMaker<THiddenKid>;
  C: TMaker<Integer>;
begin
end.
