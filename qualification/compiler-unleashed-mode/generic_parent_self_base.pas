unit generic_parent_self_base;

{ Classes that are a type argument of their own parent, for
  generic_parent_self. }
{$ifdef FPC}{$mode unleashed}{$endif}

interface

type
  TLinked<T: class> = class
  type
    TPair = record
      One: T;
      Two: array[0..1] of T;
    end;
  public
    class var Count: Integer;
  public
    Next: T;
    Pair: TPair;
    All: array of T;
    function Put(const A: T): T; virtual;
    class function TypeOfItem: string; static;
  end;

  TUnitItem<T> = class(TLinked<TUnitItem<T>>)
    V: T;
    function Put(const A: TUnitItem<T>): TUnitItem<T>; override;
  end;

  TPlainItem = class(TLinked<TPlainItem>)
    V: Integer;
  end;

implementation

function TLinked<T>.Put(const A: T): T;
begin
  Next := A;
  Pair.Two[1] := A;
  All := [A, A];
  Inc(Count);
  Result := A;
end;

class function TLinked<T>.TypeOfItem: string;
begin
  Result := T.ClassName;
end;

function TUnitItem<T>.Put(const A: TUnitItem<T>): TUnitItem<T>;
begin
  Result := inherited Put(A);
end;

end.
