unit ushort_properties_29;

{$mode unleashed}

interface

type
  TBox<T> = class
  private
    FItem: T;
    FSize: Integer := 4;
  public
    property Item;
    property Size;
    property Extra: String = 'more';
  end;

  TPlain = class
  private
    FAge: Integer := 8;
  public
    property Age;
  end;

implementation

end.
