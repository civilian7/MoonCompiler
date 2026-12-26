program generic_method_self_call;
{$ifdef FPC}{$mode unleashed}{$endif}
{$APPTYPE CONSOLE}

type
  TBox<T> = class
    V: T;
    function Total: Integer;
    class function SizeOfOne<Q>(const X: Q): Integer; static;
  end;
  TOuter<K> = class
  type
    TInner = class
      W: K;
      function Total: Integer;
      class function SizeOfOne<Q>(const X: Q): Integer; static;
    end;
  end;

function TBox<T>.Total: Integer;
begin
  Result := SizeOf(T) + SizeOfOne<T>(V);
end;

class function TBox<T>.SizeOfOne<Q>(const X: Q): Integer;
begin
  Result := SizeOf(X) * 100;
end;

function TOuter<K>.TInner.Total: Integer;
begin
  Result := SizeOfOne<K>(W);
end;

class function TOuter<K>.TInner.SizeOfOne<Q>(const X: Q): Integer;
begin
  Result := SizeOf(X) * 100 + SizeOf(K);
end;

begin
  Writeln(TBox<Byte>.Create.Total, ' ', TBox<Int64>.Create.Total, ' ', TOuter<Integer>.TInner.Create.Total);
end.
