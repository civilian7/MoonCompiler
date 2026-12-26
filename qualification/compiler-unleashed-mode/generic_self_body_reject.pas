program generic_self_body_reject;

{ Generics whose bodies need a larger specialization of themselves without end: refused,
  and the compiler comes to an end. }
{$ifdef FPC}{$mode unleashed}{$endif}
type
  TOne<T> = class
    procedure M;
  end;

  TTwo<T> = class
    procedure M;
  end;

  THolder = class
    class procedure G<T>(Depth: Integer);
  end;

procedure TOne<T>.M;
begin
  TTwo<TArray<T>>.Create.M;
end;

procedure TTwo<T>.M;
begin
  TOne<T>.Create.M;
end;

class procedure THolder.G<T>(Depth: Integer);
begin
  if Depth > 0 then
    THolder.G<TArray<T>>(Depth - 1);
end;

begin
  TOne<Integer>.Create.M;
  THolder.G<Integer>(3);
end.
