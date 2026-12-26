program generic_parent_self_reject;

{ Parents that cannot be made: errors, not a crash of the compiler. }
{$ifdef FPC}{$mode unleashed}{$endif}

type
  TLinked<T> = class
    V: T;
  end;

  TRecords<T: record> = class
    V: T;
  end;

  TOwn<T> = class(TOwn<Byte>)
    W: T;
  end;

  TGrow<T> = class(TLinked<TGrow<TArray<T>>>)
    W: T;
  end;

  TNoRecord<T> = class(TRecords<TNoRecord<T>>)
    W: T;
  end;

var
  X: TOwn<Integer>;
  Y: TGrow<Integer>;
  Z: TNoRecord<Integer>;
begin
  X := nil;
  Y := nil;
  Z := nil;
end.
