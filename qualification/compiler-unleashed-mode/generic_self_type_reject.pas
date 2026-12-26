program generic_self_type_reject;

{ A generic whose declaration needs a larger specialization of itself without
  end: refused, and the compiler comes to an end. }
{$ifdef FPC}{$mode unleashed}{$endif}
type
  TGrow<T> = class
    Other: TGrow<TArray<T>>;
  end;

  TRight<T> = class;

  TLeft<T> = class
    R: TRight<TArray<T>>;
  end;

  TRight<T> = class
    L: TLeft<T>;
  end;

var
  X: TGrow<Integer>;
  Y: TLeft<Integer>;
begin
  X := nil;
  Y := nil;
end.
